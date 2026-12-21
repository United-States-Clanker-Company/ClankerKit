const root = document.documentElement;
const theme = document.querySelector("#theme");

function updateTheme() {
  theme.setAttribute("aria-pressed", root.dataset.theme === "dark");
}
updateTheme();
theme.onclick = () => {
  root.dataset.theme = root.dataset.theme === "dark" ? "light" : "dark";
  try { localStorage.theme = root.dataset.theme; } catch {}
  updateTheme();
};

function icon(name) {
  return `<svg aria-hidden="true"><use href="icons.svg#${name}"/></svg>`;
}

function highlight(code) {
  const tokens = /"[^"\n]*"|@State\b|\b(?:let|var|struct|private|import|some|if|else|in)\b|\b[A-Z]\w*/g;
  const source = code.textContent;
  let cursor = 0;
  code.replaceChildren();
  for (const { 0: word, index } of source.matchAll(tokens)) {
    const span = document.createElement("span");
    span.className = word.startsWith('"') ? "string" : /^[A-Z]/.test(word) ? "type" : "keyword";
    span.textContent = word;
    code.append(source.slice(cursor, index), span);
    cursor = index + word.length;
  }
  code.append(source.slice(cursor));
}

function bindCopy(copy, code) {
  const label = copy.getAttribute("aria-label") || copy.textContent.trim();
  const symbol = copy.querySelector("use");
  let timer;
  copy.onclick = async () => {
    try {
      await navigator.clipboard.writeText(code.textContent);
      copy.classList.add("copied");
      symbol.setAttribute("href", "icons.svg#check");
      copy.setAttribute("aria-label", label + ", copied");
    } catch {
      code.scrollIntoView({ block: "center" });
      const range = document.createRange();
      range.selectNodeContents(code);
      const selection = getSelection();
      selection.removeAllRanges();
      selection.addRange(range);
      copy.setAttribute("aria-label", "Text selected. Copy with your keyboard.");
    }
    clearTimeout(timer);
    timer = setTimeout(() => {
      copy.classList.remove("copied");
      symbol.setAttribute("href", "icons.svg#copy");
      copy.setAttribute("aria-label", label);
    }, 1800);
  };
}

for (const block of document.querySelectorAll("pre")) {
  const code = block.querySelector("code");
  if (block.dataset.file) highlight(code);
  const copy = document.createElement("button");
  copy.setAttribute("aria-label", block.dataset.file ? "Copy " + block.dataset.file : "Copy to clipboard");
  copy.innerHTML = icon("copy");
  block.append(copy);
  bindCopy(copy, code);
}
bindCopy(document.querySelector("#package-copy"), document.querySelector("#installation pre code"));

function searchable(text) {
  return text.toLowerCase().replace(/[\s-]+/g, "");
}

const entries = Array.from(document.querySelectorAll("article section"), section => ({
  section,
  link: document.querySelector(`aside a[href="#${section.id}"]`),
  text: searchable(section.textContent),
}));

function markSection() {
  const atEnd = window.scrollY + innerHeight >= root.scrollHeight - 2;
  const current = atEnd ? entries.at(-1) : entries.findLast(entry =>
    entry.section.getBoundingClientRect().top < 160
  ) ?? entries[0];
  for (const entry of entries) {
    if (current === entry) entry.link.setAttribute("aria-current", "location");
    else entry.link.removeAttribute("aria-current");
  }
}
window.addEventListener("scroll", markSection, { passive: true });
markSection();

const search = document.querySelector("#search");
const dialog = document.querySelector("dialog");
const input = dialog.querySelector("input");
const results = document.querySelector("#results");
if (!/Mac|iPhone|iPad/.test(navigator.platform)) search.querySelector("kbd").textContent = "Ctrl K";

function findSections() {
  results.replaceChildren();
  const query = searchable(input.value);
  for (const { link, text } of entries) {
    if (!text.includes(query)) continue;
    const result = document.createElement("a");
    result.href = link.href;
    result.textContent = link.textContent;
    result.insertAdjacentHTML("beforeend", icon("arrow"));
    result.onclick = () => dialog.close();
    results.append(result);
  }
  if (!results.childElementCount) results.innerHTML = "<p>No matching sections. Try “camera” or “sheet”.</p>";
}

function openSearch() {
  input.value = "";
  findSections();
  dialog.showModal();
}
search.onclick = openSearch;
document.querySelector("#mobile-search").onclick = openSearch;
document.addEventListener("keydown", event => {
  if ((event.metaKey || event.ctrlKey) && event.key.toLowerCase() === "k") {
    event.preventDefault();
    if (dialog.open) dialog.close();
    else openSearch();
  }
});
dialog.onclick = event => {
  if (event.target === dialog) dialog.close();
};
input.oninput = findSections;
input.onkeydown = event => {
  if (event.key === "Enter") {
    event.preventDefault();
    results.firstElementChild?.click();
  }
};
dialog.onkeydown = event => {
  if (event.key === "ArrowDown" || event.key === "ArrowUp") {
    event.preventDefault();
    const target = event.key === "ArrowDown"
      ? event.target === input ? results.firstElementChild : event.target.nextElementSibling
      : event.target.previousElementSibling;
    (target ?? input).focus();
  }
};

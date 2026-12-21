const demo = document.querySelector("#demo");
const app = document.querySelector("#app");
const choices = document.querySelectorAll("[data-show]");
const wallpaper = document.querySelector("#artwork");
const reducedMotion = matchMedia("(prefers-reduced-motion: reduce)");
let pending;

function showExample(name) {
  clearTimeout(pending);
  app.classList.add("replay");
  demo.dataset.demo = name;
  for (const choice of choices) choice.setAttribute("aria-pressed", choice.dataset.show === name);
  app.replaceChildren();
  app.onkeydown = null;
  if (name === "signin") signIn();
  if (name === "payment") payment();
  if (name === "capture") capture();
  if (name === "resolve") welcome(makeSheet(), "4155550123");
}

function makeSheet() {
  const sheet = document.createElement("div");
  app.append(sheet);
  return (stage, contents) => {
    const hasFocus = sheet.contains(document.activeElement);
    sheet.className = "sheet " + stage;
    sheet.innerHTML = contents;
    if (hasFocus) app.focus({ preventScroll: true });
    return sheet;
  };
}

function signIn() {
  const display = makeSheet();
  let phone = "41555501";
  let code = "";
  let expected = "123456";
  const notice = document.createElement("button");
  notice.className = "notice";
  notice.hidden = true;
  app.append(notice);

  function close() {
    phone = "";
    notice.hidden = true;
    app.onkeydown = null;
    const sheet = display("closed", `<button aria-label="Sign in">${icon("message")}</button>`);
    sheet.querySelector("button").onclick = () => keyboard(false);
  }

  function keyboard(isCode, retry = false) {
    const stage = isCode ? "code" : "phone";
    const limit = isCode ? 6 : 10;
    const sheet = display(stage, `<div>
      <div class="bar">
        <button class="round" aria-label="${isCode ? "Back" : "Close"}">${icon(isCode ? "chevron" : "close")}</button>
        ${isCode ? "Enter code" : "Phone number"}
      </div>
      <div class="digits" aria-live="polite"></div>
      <div class="keys">
        ${[1,2,3,4,5,6,7,8,9].map(n => `<button data-digit="${n}">${n}</button>`).join("")}
        ${isCode ? '<button class="resend">Resend</button>' : "<span></span>"}
        <button data-digit="0">0</button>
        <button aria-label="Delete">${icon("delete")}</button>
      </div>
    </div>`);
    const row = sheet.querySelector(".digits");
    const remove = sheet.querySelector('[aria-label="Delete"]');
    code = "";
    if (!isCode) expected = "123456";
    notice.textContent = (retry ? "Try again · " : "") + "Use demo code " + expected;
    notice.onclick = () => edit(isCode ? expected : "4155550123");
    const back = () => {
      if (!isCode) return close();
      phone = "";
      keyboard(false);
    };
    sheet.querySelector(".round").onclick = back;
    if (isCode) {
      sheet.querySelector(".resend").onclick = () => {
        expected = expected === "123456" ? "654321" : "123456";
        keyboard(true);
      };
    }
    function edit(value) {
      if (value.length > limit) return;
      if (isCode) code = value;
      else phone = value;
      remove.disabled = !value.length;
      const count = isCode ? limit : value.length;
      while (row.children.length > count) row.lastChild.remove();
      for (let index = 0; index < count; index++) {
        const digit = value[index] ?? "";
        if (row.children[index]?.textContent === digit) continue;
        const span = document.createElement("span");
        span.textContent = digit;
        if (row.children[index]) row.children[index].replaceWith(span);
        else row.append(span);
      }
      notice.hidden = !isCode && value.length > 0;
      if (!isCode) notice.textContent = "Use demo number 415 555 0123";
      if (value.length !== limit) return;
      if (!isCode && !/^[2-9]\d{2}[2-9]\d{6}$/.test(value)) {
        notice.hidden = false;
        notice.textContent = "Invalid number · Try 415 555 0123";
        return;
      }
      notice.hidden = true;
      app.onkeydown = null;
      app.focus({ preventScroll: true });
      sheet.inert = true;
      pending = setTimeout(() => {
        sheet.inert = false;
        display(stage, '<div class="wait" role="status" aria-label="Checking"></div>');
        pending = setTimeout(() => {
          if (!isCode) keyboard(true);
          else if (code === expected) welcome(display, phone, close);
          else keyboard(true, true);
        }, 590);
      }, 250);
    }
    const append = digit => edit((isCode ? code : phone) + digit);
    for (const key of sheet.querySelectorAll("[data-digit]")) key.onclick = () => append(key.dataset.digit);
    remove.onclick = () => edit((isCode ? code : phone).slice(0, -1));
    app.onkeydown = event => {
      if (event.metaKey || event.altKey || event.ctrlKey) return;
      if (/^\d$/.test(event.key)) append(event.key);
      if (event.key === "Backspace") remove.click();
      if (event.key === "Escape") back();
    };
    edit(isCode ? code : phone);
  }
  keyboard(false);
}

function welcome(display, phone, close) {
  const number = `+1 (${phone.slice(0, 3)}) ${phone.slice(3, 6)}-${phone.slice(6)}`;
  const sheet = display("home", `<div>
    <strong>Welcome<br>home.</strong>
    <button class="flag" aria-label="Report a bug">${icon("flag")}</button>
    <canvas class="portrait" width="600" height="600"></canvas>
    <small>Verified number</small>
    ${number}
    ${close ? '<button class="done">Done</button>' : ""}
  </div>
  <section class="resolve" role="dialog" aria-label="Report a bug" inert>
    <div class="panel">
      <div class="report-pages">
        <form>
          <div class="bar">What went wrong?
            <button type="button" class="round" aria-label="Close report">${icon("close")}</button>
          </div>
          <textarea aria-label="Describe the issue" placeholder="Describe the issue…"></textarea>
          <p role="alert" hidden>Describe the issue before submitting.</p>
          <button class="pay">Submit report</button>
        </form>
        <div class="follow-up" inert>
          <div class="bar">
            <button class="round" aria-label="Back">${icon("chevron")}</button>
            <span role="heading" aria-level="2" tabindex="-1" aria-describedby="contact">Can we follow up?</span>
          </div>
          <span id="contact">We’ll only text ${number} if we need more details about your report.</span>
          <button class="pay">Yes, text me</button>
          <button class="pay secondary">No thanks</button>
        </div>
      </div>
      <div class="confirmation">
        <span class="success">${icon("check")}</span>
        <span role="status"></span>
      </div>
    </div>
  </section>`);
  const home = sheet.firstElementChild;
  home.querySelector("canvas").getContext("2d").drawImage(wallpaper, 0, 0, 600, 600);
  if (close) home.querySelector(".done").onclick = close;
  const flag = home.querySelector(".flag");
  const layer = sheet.querySelector(".resolve");
  const form = layer.querySelector("form");
  const field = form.querySelector("textarea");
  const error = form.querySelector("p");
  const followUp = layer.querySelector(".follow-up");
  const status = layer.querySelector('[role="status"]');

  function dismiss() {
    form.inert = true;
    layer.dataset.stage = "closing";
    pending = setTimeout(() => {
      layer.inert = true;
      home.inert = false;
      flag.focus({ preventScroll: true });
    }, reducedMotion.matches ? 0 : 420);
  }

  function editReport() {
    followUp.inert = true;
    form.inert = false;
    layer.dataset.stage = "form";
    field.focus({ preventScroll: true });
  }

  flag.onclick = () => {
    home.inert = true;
    layer.inert = false;
    field.value = status.textContent = "";
    error.hidden = true;
    editReport();
  };
  field.oninput = () => { error.hidden = true; };
  form.querySelector(".round").onclick = dismiss;
  followUp.querySelector(".round").onclick = editReport;
  app.onkeydown = event => {
    if (event.key !== "Escape" || layer.inert) return;
    if (!form.inert) dismiss();
    else if (!followUp.inert) editReport();
  };
  form.onsubmit = event => {
    event.preventDefault();
    if (!field.value.trim()) {
      error.hidden = false;
      field.focus({ preventScroll: true });
      return;
    }
    form.inert = true;
    followUp.inert = false;
    layer.dataset.stage = "follow-up";
    followUp.querySelector('[role="heading"]').focus({ preventScroll: true });
  };
  for (const choice of followUp.querySelectorAll(".pay")) {
    choice.onclick = () => {
      followUp.inert = true;
      const answer = choice.textContent;
      choice.textContent = "Submitting…";
      pending = setTimeout(() => {
        layer.dataset.stage = "success";
        status.textContent = "Report submitted";
        choice.textContent = answer;
        pending = setTimeout(dismiss, 1100);
      }, 600);
    };
  }
}

function capture() {
  app.innerHTML = `<div class="capture" data-stage="live">
    <button class="shutter" aria-label="Take photo">${icon("camera")}</button>
    <button class="picture" aria-label="Preview photo" disabled></button>
    <button class="round" aria-label="Close camera">${icon("close")}</button>
  </div>`;
  const camera = app.firstElementChild;
  const shutter = camera.querySelector(".shutter");
  const picture = camera.querySelector(".picture");
  const close = camera.querySelector(".round");
  let hasShot = false;

  function stage(next) {
    camera.dataset.stage = next;
    picture.disabled = next !== "thumbnail";
    shutter.hidden = next === "preview";
    shutter.setAttribute("aria-label", next === "live" ? "Take photo" : "Open camera");
    close.hidden = next === "idle" || next === "thumbnail";
    close.setAttribute("aria-label", next === "preview" ? "Close photo" : "Close camera");
  }

  shutter.onclick = () => {
    if (camera.dataset.stage !== "live") return stage("live");
    hasShot = true;
    if (!reducedMotion.matches) {
      picture.animate([{ filter: "brightness(2)" }, { filter: "none" }], 350);
    }
    stage("thumbnail");
  };
  close.onclick = () => {
    stage(hasShot ? "thumbnail" : "idle");
    (hasShot ? picture : shutter).focus({ preventScroll: true });
  };
  picture.onclick = () => {
    stage("preview");
    close.focus({ preventScroll: true });
  };
  app.onkeydown = event => {
    if (event.key === "Escape" && !close.hidden) close.click();
  };
}

function payment() {
  const display = makeSheet();
  let card = false;
  let outcome = "Approve";

  function close() {
    card = false;
    outcome = "Approve";
    const sheet = display("closed buy", `<button>${icon("sparkle")} Upgrade to Pro</button>`);
    sheet.querySelector("button").onclick = () => checkout();
  }

  function studio() {
    clearTimeout(pending);
    const sheet = display("home", `<div class="studio">
      <strong>Studio</strong>
      <button class="done">Done</button>
      <canvas width="600" height="940"></canvas>
      <button class="pay">New variation</button>
    </div>`);
    const image = sheet.querySelector("canvas");
    image.getContext("2d").drawImage(wallpaper, 0, 0, image.width, image.height);
    let hue = 253;
    image.style.filter = `hue-rotate(${hue}deg)`;
    sheet.querySelector(".pay").onclick = () => {
      hue += 53;
      image.style.filter = `hue-rotate(${hue}deg)`;
    };
    sheet.querySelector(".done").onclick = close;
  }

  function receipt() {
    const sheet = display("receipt", `<div>
      <span class="success">${icon("check")}</span>
      <strong>You’re Pro</strong>
      <button class="pay">
        <span>Create something</span> ${icon("arrow")}
      </button>
    </div>`);
    sheet.querySelector("button").onclick = studio;
    if (!reducedMotion.matches) {
      const label = sheet.querySelector("button span");
      label.textContent = "Create without limits";
      pending = setTimeout(() => {
        label.textContent = "Create something";
        label.animate([{ opacity: 0, transform: "translateY(90%)", filter: "blur(3px)" }, {}], 440);
      }, 1800);
    }
  }

  function authorize() {
    const delayed = outcome === "Delayed approval";
    display("checkout", `<div class="wait" role="status" aria-label="Processing payment"></div>`);
    pending = setTimeout(() => {
      if (outcome === "Decline once") {
        outcome = "Approve";
        checkout(true);
      } else if (delayed) {
        display("checkout", '<div class="wait" role="status">Checking payment…</div>');
        pending = setTimeout(receipt, 1800);
      } else receipt();
    }, 930);
  }

  function checkout(declined = false) {
    const sheet = display("checkout" + (card ? " card" : "") + (declined ? " declined" : ""), `<div>
      <div class="bar">
        <button class="round" aria-label="Close checkout">${icon("close")}</button>
        Demo checkout
        <label class="round">•••
          <select aria-label="Payment result">
            <option>Approve</option><option>Decline once</option><option>Delayed approval</option>
          </select>
        </label>
      </div>
      <div class="product">
        <span>${icon("sparkle")}</span>
        <div><strong>Pro</strong>One-time upgrade</div>
        <b>$19.99</b>
      </div>
      ${declined ? '<p role="status">Payment declined. Try again.</p>' : ""}
      ${card ? `<div class="method">${icon("card")} Demo card <span>•••• 4242</span></div>` : ""}
      <button class="pay">${card ? "Pay $19.99" : "Pay with wallet"}</button>
      <button class="switch">${card ? "Pay with wallet instead" : "Pay by card"}</button>
    </div>`);
    sheet.querySelector("button").onclick = close;
    const select = sheet.querySelector("select");
    select.value = outcome;
    select.onchange = () => { outcome = select.value; };
    sheet.querySelector(".pay").onclick = authorize;
    sheet.querySelector(".switch").onclick = () => {
      card = !card;
      checkout();
    };
  }
  checkout();
}

for (const choice of choices) {
  choice.onclick = event => {
    showExample(choice.dataset.show);
    demo.scrollIntoView({ block: "nearest" });
    if (event.detail === 0) app.focus({ preventScroll: true });
  };
}
for (const link of document.querySelectorAll("[data-example]")) {
  link.onclick = () => showExample(link.dataset.example);
}
document.querySelector("#reset").onclick = () => showExample(demo.dataset.demo);
signIn();

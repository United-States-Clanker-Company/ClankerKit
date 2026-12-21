// Port of Example/SurfaceAuth/Artwork.swift. The three examples share one folded wallpaper.
function drawWallpaper() {
  const canvas = document.querySelector("#artwork");
  const ctx = canvas.getContext("2d");
  const { width: w, height: h } = canvas;
  ctx.fillStyle = "#34060e";
  ctx.fillRect(0, 0, w, h);
  const colors = ["#340313", "#c30a16", "#ff4614", "#ffb457", "#ff410a", "#a3050e", "#2b0114"];
  for (let i = 0; i <= 68; i++) {
    const t = i / 68;
    const left = h * (t * 1.13 - .14);
    const right = h * (t * .9 + .02);
    const center = w * (1.25 - 1.6 * t);
    const light = ctx.createLinearGradient(center - w * .95, 0, center + w * .95, 0);
    colors.forEach((color, index) => light.addColorStop(index / (colors.length - 1), color));
    ctx.beginPath();
    ctx.moveTo(0, left);
    ctx.bezierCurveTo(w * (.72 - .44 * t), left + h * (.56 - .84 * t),
      w * (.12 + .58 * t), right - h * (.25 - .75 * t), w, right);
    ctx.lineTo(w, h * 1.5);
    ctx.lineTo(0, h * 1.5);
    ctx.fillStyle = light;
    ctx.fill();
    ctx.strokeStyle = "#4b100e4d";
    ctx.lineWidth = w / 410;
    ctx.stroke();
  }
  const shade = ctx.createLinearGradient(0, 0, 0, h);
  shade.addColorStop(0, "#10000a63");
  shade.addColorStop(.32, "#10000a00");
  shade.addColorStop(.5, "#10000a00");
  shade.addColorStop(1, "#10000acf");
  ctx.fillStyle = shade;
  ctx.fillRect(0, 0, w, h);
}
drawWallpaper();

const waves = document.querySelector("#waves");
const device = document.querySelector(".device");

function drawWaves() {
  const { width, height, top } = waves.getBoundingClientRect();
  const phone = device.getBoundingClientRect();
  const x = phone.left + phone.width / 2;
  const y = phone.top - top + phone.height * .45;
  const w = Math.max(360, width - x);
  const h = phone.height;
  const scale = Math.min(window.devicePixelRatio, 2);
  waves.width = width * scale;
  waves.height = height * scale;
  const ctx = waves.getContext("2d");
  ctx.scale(scale, scale);
  ctx.translate(x, y);
  const fade = ctx.createLinearGradient(-w, 0, w, 0);
  fade.addColorStop(0, "#ff691900");
  fade.addColorStop(.28, "#ff842d30");
  fade.addColorStop(.66, "#ff70276b");
  fade.addColorStop(1, "#ff6b193d");
  ctx.strokeStyle = fade;
  ctx.lineWidth = .8;
  for (let i = 0; i < 65; i++) {
    const t = i / 64;
    ctx.beginPath();
    ctx.moveTo(-w, h * (.15 + .5 * t));
    ctx.bezierCurveTo(-w * .5, h * (.06 + t * .64), -w * .55, h * (-.4 + t * .64), 0, h * (-.2 + .57 * t));
    ctx.bezierCurveTo(w * .51, h * (t * .5), w * .64, h * (-.47 + t * .55), w + 1, h * (-.41 + .9 * t));
    ctx.stroke();
  }
}
const observer = new ResizeObserver(drawWaves);
observer.observe(waves);
observer.observe(device);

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

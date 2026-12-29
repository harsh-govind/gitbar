const RAIL_GAP = 46;
const STEP = 74;

function randomizer(seed) {
  let value = seed;
  return () => {
    value = (value * 16807) % 2147483647;
    return value / 2147483647;
  };
}

function paint(canvas) {
  const { width, height } = canvas.getBoundingClientRect();
  const ratio = window.devicePixelRatio || 1;
  canvas.width = width * ratio;
  canvas.height = height * ratio;

  const context = canvas.getContext("2d");
  const random = randomizer(20_26);
  const color = getComputedStyle(canvas).getPropertyValue("--graph");
  context.scale(ratio, ratio);
  context.strokeStyle = color;
  context.fillStyle = color;
  context.lineWidth = 2;

  for (let rail = 0; rail * RAIL_GAP < width + RAIL_GAP; rail += 1) {
    const x = rail * RAIL_GAP + 20;
    context.beginPath();
    context.moveTo(x, 0);
    context.lineTo(x, height);
    context.stroke();

    for (let y = random() * STEP; y < height; y += STEP * (0.6 + random())) {
      context.beginPath();
      context.arc(x, y, 5, 0, Math.PI * 2);
      context.fill();
      if (random() < 0.34) {
        const direction = random() < 0.5 ? -1 : 1;
        const target = x + direction * RAIL_GAP;
        context.beginPath();
        context.moveTo(x, y);
        context.bezierCurveTo(x, y + 34, target, y + 22, target, y + 60);
        context.stroke();
      }
    }
  }
}

export function drawGraph() {
  const canvas = document.getElementById("graph");
  new ResizeObserver(() => paint(canvas)).observe(canvas);
  matchMedia("(prefers-color-scheme: dark)").addEventListener("change", () => paint(canvas));
}

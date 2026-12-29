import { createPulses, createRails, paintPulse, paintRail } from "./graph-shapes.js";

const FRAME_TIME = 33;
const canMove = matchMedia("(prefers-reduced-motion: no-preference) and (min-width: 900px)");

export function drawGraph() {
  const canvas = document.getElementById("graph");
  const context = canvas.getContext("2d");
  const styles = getComputedStyle(canvas);
  const color = styles.getPropertyValue("--graph");
  const accent = styles.getPropertyValue("--accent");
  const backdrop = document.createElement("canvas");
  const pulses = createPulses();
  let size = { width: 0, height: 0, ratio: 1 };
  let railCount = 0;
  let frame = 0;
  let lastPaint = 0;

  function resize() {
    const { width, height } = canvas.getBoundingClientRect();
    const ratio = Math.min(window.devicePixelRatio || 1, 2);
    size = { width, height, ratio };
    for (const target of [canvas, backdrop]) {
      target.width = width * ratio;
      target.height = height * ratio;
    }
    paintBackdrop();
    paint(0);
  }

  function paintBackdrop() {
    const layer = backdrop.getContext("2d");
    const rails = createRails(size.width, size.height);
    railCount = rails.length;
    layer.scale(size.ratio, size.ratio);
    layer.lineWidth = 1.5;
    layer.strokeStyle = color;
    layer.fillStyle = color;
    for (const rail of rails) paintRail(layer, rail, size.height);
  }

  function paint(time) {
    context.setTransform(1, 0, 0, 1, 0, 0);
    context.clearRect(0, 0, canvas.width, canvas.height);
    if (canvas.width > 0) context.drawImage(backdrop, 0, 0);
    if (!canMove.matches) return;
    context.scale(size.ratio, size.ratio);
    context.lineWidth = 1.5;
    for (const pulse of pulses) {
      paintPulse(context, pulse, { seconds: time / 1000, railCount, height: size.height, accent });
    }
  }

  function loop(time) {
    if (time - lastPaint >= FRAME_TIME) {
      lastPaint = time;
      paint(time);
    }
    frame = requestAnimationFrame(loop);
  }

  new ResizeObserver(resize).observe(canvas);
  new IntersectionObserver(([entry]) => {
    cancelAnimationFrame(frame);
    if (entry.isIntersecting && canMove.matches) frame = requestAnimationFrame(loop);
  }).observe(canvas);
}

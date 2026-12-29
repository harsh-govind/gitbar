const RAIL_GAP = 58;
const STEP = 92;
const PULSES = 14;

function randomizer(seed) {
  let value = seed;
  return () => {
    value = (value * 16807) % 2147483647;
    return value / 2147483647;
  };
}

function createNodes(width, height) {
  const random = randomizer(2026);
  const rails = Math.ceil(width / RAIL_GAP) + 1;
  return Array.from({ length: rails }, (_, rail) => {
    const nodes = [];
    for (let y = random() * STEP; y < height; y += STEP * (0.6 + random())) {
      const turn = random() < 0.34 ? (random() < 0.5 ? -1 : 1) : 0;
      nodes.push({ x: rail * RAIL_GAP + 24, y, turn });
    }
    return nodes;
  });
}

function createPulses() {
  const random = randomizer(77);
  return Array.from({ length: PULSES }, () => ({
    lane: random(),
    offset: random(),
    speed: 18 + random() * 26,
  }));
}

export function drawGraph() {
  const canvas = document.getElementById("graph");
  const context = canvas.getContext("2d");
  const color = getComputedStyle(canvas).getPropertyValue("--graph");
  const accent = getComputedStyle(canvas).getPropertyValue("--accent");
  const isStill = matchMedia("(prefers-reduced-motion: reduce)");
  const pulses = createPulses();
  let size = { width: 0, height: 0 };
  let rails = [];
  let frame = 0;

  function resize() {
    const { width, height } = canvas.getBoundingClientRect();
    const ratio = window.devicePixelRatio || 1;
    size = { width, height };
    canvas.width = width * ratio;
    canvas.height = height * ratio;
    context.scale(ratio, ratio);
    rails = createNodes(width, height);
    paint(0);
  }

  function paintRail(nodes) {
    if (nodes.length === 0) return;
    const { x } = nodes[0];
    context.beginPath();
    context.moveTo(x, 0);
    context.lineTo(x, size.height);
    for (const { y, turn } of nodes) {
      if (turn === 0) continue;
      const target = x + turn * RAIL_GAP;
      context.moveTo(x, y);
      context.bezierCurveTo(x, y + 42, target, y + 28, target, y + 74);
    }
    context.stroke();
    for (const { y } of nodes) {
      context.beginPath();
      context.arc(x, y, 4, 0, Math.PI * 2);
      context.fill();
    }
  }

  function paintPulse({ lane, offset, speed }, seconds) {
    const x = Math.floor(lane * rails.length) * RAIL_GAP + 24;
    const y = (offset * size.height + seconds * speed) % (size.height + 80);
    const trail = context.createLinearGradient(0, y - 70, 0, y);
    trail.addColorStop(0, "transparent");
    trail.addColorStop(1, accent);
    context.strokeStyle = trail;
    context.beginPath();
    context.moveTo(x, y - 70);
    context.lineTo(x, y);
    context.stroke();
  }

  function paint(time) {
    context.clearRect(0, 0, size.width, size.height);
    context.lineWidth = 1.5;
    context.strokeStyle = color;
    context.fillStyle = color;
    rails.forEach(paintRail);
    if (!isStill.matches) pulses.forEach((pulse) => paintPulse(pulse, time / 1000));
  }

  function loop(time) {
    paint(time);
    frame = requestAnimationFrame(loop);
  }

  new ResizeObserver(resize).observe(canvas);
  new IntersectionObserver(([entry]) => {
    cancelAnimationFrame(frame);
    if (entry.isIntersecting && !isStill.matches) frame = requestAnimationFrame(loop);
  }).observe(canvas);
}

const RAIL_GAP = 58;
const RAIL_START = 24;
const STEP = 92;
const PULSES = 14;
const TRAIL = 70;

function randomizer(seed) {
  let value = seed;
  return () => {
    value = (value * 16807) % 2147483647;
    return value / 2147483647;
  };
}

export function createRails(width, height) {
  const random = randomizer(2026);
  const count = Math.ceil(width / RAIL_GAP) + 1;
  return Array.from({ length: count }, (_, rail) => {
    const nodes = [];
    for (let y = random() * STEP; y < height; y += STEP * (0.6 + random())) {
      const turn = random() < 0.34 ? (random() < 0.5 ? -1 : 1) : 0;
      nodes.push({ x: rail * RAIL_GAP + RAIL_START, y, turn });
    }
    return nodes;
  });
}

export function createPulses() {
  const random = randomizer(77);
  return Array.from({ length: PULSES }, () => ({
    lane: random(),
    offset: random(),
    speed: 18 + random() * 26,
  }));
}

export function paintRail(context, nodes, height) {
  if (nodes.length === 0) return;
  const { x } = nodes[0];
  context.beginPath();
  context.moveTo(x, 0);
  context.lineTo(x, height);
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

export function paintPulse(context, { lane, offset, speed }, { seconds, railCount, height, accent }) {
  const x = Math.floor(lane * railCount) * RAIL_GAP + RAIL_START;
  const y = (offset * height + seconds * speed) % (height + TRAIL);
  const trail = context.createLinearGradient(0, y - TRAIL, 0, y);
  trail.addColorStop(0, "transparent");
  trail.addColorStop(1, accent);
  context.strokeStyle = trail;
  context.beginPath();
  context.moveTo(x, y - TRAIL);
  context.lineTo(x, y);
  context.stroke();
}

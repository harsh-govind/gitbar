import { highlight } from "./html.js";

const OURS = '  return t + " °C";';
const THEIRS = '  return toFahrenheit(t) + " °F";';
const CHOICES = [
  ["ours", "Current"],
  ["theirs", "Incoming"],
  ["both", "Both"],
];
const RESULTS = { ours: [OURS], theirs: [THEIRS], both: [OURS, THEIRS] };

function side(kind, title, branch, text, choice) {
  const isDropped = choice && choice !== "both" && choice !== kind;
  return `
    <div class="side side-${kind} ${isDropped ? "is-dropped" : ""}">
      <strong>${title}<small>${branch}</small></strong>
      <pre>${highlight(text)}</pre>
    </div>`;
}

export function startConflictDemo() {
  const demo = document.getElementById("conflict-demo");
  let choice = null;

  function render() {
    const lines = ["export function format(t) {", ...(RESULTS[choice] ?? []), "}"];
    const buttons = CHOICES.map(
      ([id, label]) =>
        `<button type="button" data-choice="${id}" aria-pressed="${choice === id}">${label}</button>`,
    );
    demo.innerHTML = `
      <div class="demo-bar"><span>src/forecast.js, line 9</span>${buttons.join("")}</div>
      ${side("ours", "Current", "main", OURS, choice)}
      ${side("theirs", "Incoming", "feature/units", THEIRS, choice)}
      <div class="demo-result">${choice ? "The file will read:" : "Choose what to keep."}</div>
      <pre>${lines.map((line) => highlight(line)).join("\n")}${choice ? "" : "\n "}</pre>`;
  }

  demo.addEventListener("click", ({ target }) => {
    const picked = target.dataset.choice;
    if (!picked) return;
    choice = choice === picked ? null : picked;
    render();
    demo.querySelector(`[data-choice="${picked}"]`).focus();
  });
  render();
}

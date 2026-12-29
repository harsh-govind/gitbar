import { plural } from "./html.js";

const COMMITS = ["fix typo", "Show a full week", "Add a degree sign"];

export function startTidyDemo() {
  const demo = document.getElementById("tidy-demo");
  const squashed = new Set([0]);

  function render() {
    const rows = COMMITS.map((subject, index) => {
      const isSquashed = squashed.has(index);
      const isLast = index === COMMITS.length - 1;
      const button = `<button type="button" data-index="${index}">${isSquashed ? "Keep" : "Squash"}</button>`;
      return `
        <div class="tidy ${isSquashed ? "is-squashed" : ""}">
          <span>${isSquashed ? "↳ " : ""}${subject}</span>${isLast ? "" : button}
        </div>`;
    });
    demo.innerHTML = `${rows.join("")}
      <div class="demo-result">3 commits become ${plural(COMMITS.length - squashed.size, "commit")}. Your files stay the same.</div>`;
  }

  demo.addEventListener("click", ({ target }) => {
    const { index } = target.dataset;
    if (index === undefined) return;
    if (!squashed.delete(Number(index))) squashed.add(Number(index));
    render();
    demo.querySelector(`[data-index="${index}"]`).focus();
  });
  render();
}

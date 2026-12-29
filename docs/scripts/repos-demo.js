const REPOS = [
  { name: "weather-app", state: "3 changed", canPull: false },
  { name: "docs-site", state: "2 to pull", canPull: true },
  { name: "api", state: "5 to pull", canPull: true },
  { name: "mobile", state: "1 to push, 1 to pull", canPull: false },
];

export function startReposDemo() {
  const demo = document.getElementById("repos-demo");
  let isPulled = false;

  function render() {
    const rows = REPOS.map(({ name, state, canPull }) => {
      const text = canPull && isPulled ? "Up to date" : state;
      return `<div class="repo"><strong>${name}</strong><span>${text}</span></div>`;
    });
    demo.innerHTML = `
      <div class="demo-bar">
        <span>All repositories</span>
        <button type="button">${isPulled ? "Reset" : "Pull 2"}</button>
      </div>${rows.join("")}`;
  }

  demo.addEventListener("click", ({ target }) => {
    if (target.tagName !== "BUTTON") return;
    isPulled = !isPulled;
    render();
    demo.querySelector("button").focus();
  });
  render();
}

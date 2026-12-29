import { commit, createState, isIncluded, push, toggleFile, toggleLine } from "./state.js";
import * as views from "./views.js";

const SHELL = `
  <div class="panel-toolbar"></div>
  <div class="panel-body">
    <div class="panel-side">
      <div class="panel-tabs" role="tablist"></div>
      <div class="panel-list"></div>
      <form class="commit-box">
        <input id="demo-summary" type="text" placeholder="Summary" aria-label="Commit summary" autocomplete="off" />
        <button type="submit" class="primary"></button>
      </form>
    </div>
    <div class="diff" tabindex="0" aria-label="Changes in the selected file"></div>
  </div>`;

function announce(step) {
  document.dispatchEvent(new CustomEvent("demo", { detail: step }));
}

export function startPanel() {
  const panel = document.getElementById("panel");
  const icon = document.getElementById("status-icon");
  panel.innerHTML = SHELL;
  const find = (selector) => panel.querySelector(selector);
  const summary = find("#demo-summary");
  let state = createState();

  function render() {
    const focused = document.activeElement?.closest?.("[data-line], [data-include], [data-file], [data-tab]");
    const key = focused && Object.entries(focused.dataset)[0];
    find(".panel-toolbar").innerHTML = views.toolbar(state);
    find(".panel-tabs").innerHTML = views.tabs(state);
    find(".panel-list").innerHTML = views.list(state);
    find(".diff").innerHTML = views.diff(state);
    if (summary.value !== state.summary) summary.value = state.summary;
    updateCommit();
    updateStatus();
    if (key) find(`[data-${key[0]}="${CSS.escape(key[1])}"]`)?.focus({ preventScroll: true });
  }

  function updateCommit() {
    const button = find(".commit-box button");
    button.textContent = views.commitLabel(state);
    button.disabled = !state.summary.trim() || !state.files.some(isIncluded);
  }

  function updateStatus() {
    const isWaiting = state.files.length > 0 || state.ahead > 0;
    document.getElementById("status-dot").classList.toggle("is-clear", !isWaiting);
    document.getElementById("status-label").textContent = isWaiting ? "GitBar, work is waiting" : "GitBar";
    document.getElementById("panel-hint").textContent = views.hint(state);
  }

  function setOpen(isOpen) {
    panel.classList.toggle("is-closed", !isOpen);
    icon.setAttribute("aria-expanded", String(isOpen));
    if (isOpen) panel.scrollIntoView({ block: "nearest" });
  }

  const toggle = () => setOpen(panel.classList.contains("is-closed") || !isNearTop());
  const isNearTop = () => panel.getBoundingClientRect().bottom > 80;

  panel.addEventListener("click", ({ target }) => {
    const button = target.closest("button");
    if (!button || button.type === "submit") return;
    const { action, tab, file, line } = button.dataset;
    if (action === "push") {
      push(state);
      announce("pushed");
    }
    if (action === "reset") state = createState();
    if (tab) state.tab = tab;
    if (file) state.selected = file;
    if (line) toggleLine(state.files.find(({ path }) => path === state.selected), Number(line));
    render();
  });

  panel.addEventListener("change", ({ target }) => {
    const path = target.dataset.include;
    if (!path) return;
    toggleFile(state.files.find((file) => file.path === path));
    render();
  });

  summary.addEventListener("input", () => {
    state.summary = summary.value;
    updateCommit();
  });

  find(".commit-box").addEventListener("submit", (event) => {
    event.preventDefault();
    commit(state);
    announce("committed");
    render();
  });

  icon.addEventListener("click", toggle);
  addEventListener("keydown", (event) => {
    if (event.ctrlKey && event.altKey && event.code === "KeyG") {
      event.preventDefault();
      toggle();
    }
  });

  render();
}

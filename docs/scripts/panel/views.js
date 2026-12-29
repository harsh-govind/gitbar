import { escape, highlight, plural } from "../html.js";
import { changedLines, isIncluded } from "./state.js";

const SIGNS = { add: "+", del: "−", context: " " };

export function toolbar(state) {
  const canPush = state.ahead > 0;
  return `
    <div><small>Current repository</small><strong>weather-app</strong></div>
    <div><small>Current branch</small><strong>main</strong></div>
    <button type="button" data-action="push" ${canPush ? "" : "disabled"}>
      <strong>${canPush ? `Push origin ↑${state.ahead}` : "Fetch origin"}</strong>
      <small>${canPush ? `${plural(state.ahead, "commit")} only on this Mac` : state.synced}</small>
    </button>`;
}

export function tabs(state) {
  const tab = (id, label) => `
    <button type="button" role="tab" data-tab="${id}" aria-selected="${state.tab === id}">${label}</button>`;
  const count = state.files.length ? ` ${state.files.length}` : "";
  return tab("changes", `Changes${count}`) + tab("history", "History");
}

function fileRow(file, selected) {
  return `
    <div class="file ${file.path === selected ? "is-selected" : ""}">
      <input type="checkbox" data-include="${file.path}" aria-label="Include ${file.path}"
        ${isIncluded(file) ? "checked" : ""} />
      <button type="button" data-file="${file.path}">
        ${file.path}<span class="kind-${file.kind}">${file.kind}</span>
      </button>
    </div>`;
}

function commitRow({ subject, when }) {
  return `<div class="commit">${escape(subject)}<small>You, ${when}</small></div>`;
}

export function list(state) {
  return state.tab === "history"
    ? state.commits.map(commitRow).join("")
    : state.files.map((file) => fileRow(file, state.selected)).join("");
}

function gutter(line, index, file) {
  const numbers = `<span>${line.old ?? ""}</span><span>${line.now ?? ""}</span>`;
  if (line.kind === "context") return `<div class="row-gutter">${numbers}</div>`;
  const isPicked = !file.skipped.has(index);
  const label = `Line ${line.now ?? line.old}, ${line.kind === "add" ? "added" : "removed"}`;
  return `
    <button type="button" class="row-gutter ${isPicked ? "is-picked" : ""}" data-line="${index}"
      aria-pressed="${isPicked}" aria-label="${label}">${numbers}</button>`;
}

function row(line, index, file) {
  return `
    <div class="row row-${line.kind}">
      ${gutter(line, index, file)}
      <span class="row-sign sign-${line.kind}" aria-hidden="true">${SIGNS[line.kind]}</span>
      <code>${file.path.endsWith(".js") ? highlight(line.text) : escape(line.text)}</code>
    </div>`;
}

export function diff(state) {
  const file = state.files.find(({ path }) => path === state.selected);
  if (!file) return allClear(state);
  const count = (kind) => file.lines.filter((line) => line.kind === kind).length;
  return `
    <div class="diff-title">
      <span>${file.path}</span>
      <span><span class="plus">+${count("add")}</span> <span class="minus">−${count("del")}</span></span>
    </div>
    <div class="hunk">${file.hunk}</div>
    ${file.lines.map((line, index) => row(line, index, file)).join("")}`;
}

function allClear(state) {
  return state.ahead > 0
    ? `<div class="all-clear">
        <strong>No local changes</strong>
        <span>${plural(state.ahead, "commit")} to push to origin.</span>
        <button type="button" class="primary" data-action="push">Push</button>
      </div>`
    : `<div class="all-clear">
        <strong>All done, and the dot is gone</strong>
        <span>The menu bar icon shows one again when work is waiting.</span>
        <a href="https://github.com/harsh-govind/gitbar">Liked it? Star GitBar on GitHub</a>
        <button type="button" class="quiet" data-action="reset">Start over</button>
      </div>`;
}

export function commitLabel(state) {
  const count = state.files.filter(isIncluded).length;
  return count === 0 ? "Commit to main" : `Commit ${plural(count, "file")} to main`;
}

export function hint(state) {
  const skipped = state.files.reduce((sum, file) => sum + file.skipped.size, 0);
  const total = state.files.reduce((sum, file) => sum + changedLines(file).length, 0);
  if (total === 0) return "Press ⌃⌥G or click the icon above to close the panel.";
  if (skipped === 0) return "This one works. Click a line number to leave that line out, then commit.";
  return `${plural(skipped, "line")} left out. ${skipped === 1 ? "It stays" : "They stay"} in your working copy.`;
}

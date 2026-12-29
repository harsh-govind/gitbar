import { COMMITS, FILES } from "../data/demo.js";

export function createState() {
  return {
    files: FILES.map((file) => ({ ...file, skipped: new Set() })),
    selected: FILES[0].path,
    tab: "changes",
    commits: [...COMMITS],
    ahead: 0,
    summary: "Show a full week",
    synced: "Fetched just now",
  };
}

export function changedLines(file) {
  return file.lines.flatMap((line, index) => (line.kind === "context" ? [] : [index]));
}

export function isIncluded(file) {
  return file.skipped.size < changedLines(file).length;
}

export function toggleLine(file, index) {
  if (!file.skipped.delete(index)) file.skipped.add(index);
}

export function toggleFile(file) {
  file.skipped = file.skipped.size === 0 ? new Set(changedLines(file)) : new Set();
}

function settle(line, isSkipped) {
  if (line.kind === "context" || isSkipped) return [line];
  return line.kind === "add" ? [{ ...line, kind: "context", old: line.now }] : [];
}

function leftover(file) {
  const lines = file.lines.flatMap((line, index) => settle(line, file.skipped.has(index)));
  const kind = isIncluded(file) ? "M" : file.kind;
  return { ...file, kind, lines, skipped: new Set() };
}

export function commit(state) {
  state.files = state.files.filter((file) => file.skipped.size > 0).map(leftover);
  state.commits.unshift({ subject: state.summary, when: "just now" });
  state.selected = state.files[0]?.path;
  state.ahead += 1;
  state.summary = "";
}

export function push(state) {
  state.ahead = 0;
  state.synced = "Pushed just now";
}

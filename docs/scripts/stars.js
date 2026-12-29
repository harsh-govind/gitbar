import { plural } from "./html.js";

const API = "https://api.github.com/repos/harsh-govind/gitbar";
const CACHE_KEY = "gitbar-stars";
const CACHE_TIME = 10 * 60_000;
const GOAL = 225;

function readCache() {
  try {
    const cached = JSON.parse(sessionStorage.getItem(CACHE_KEY));
    return cached && Date.now() - cached.at < CACHE_TIME ? cached.stars : null;
  } catch {
    return null;
  }
}

function writeCache(stars) {
  try {
    sessionStorage.setItem(CACHE_KEY, JSON.stringify({ stars, at: Date.now() }));
  } catch {
    return;
  }
}

async function loadStars() {
  const cached = readCache();
  if (cached !== null) return cached;
  try {
    const response = await fetch(API);
    if (!response.ok) return null;
    const { stargazers_count: stars } = await response.json();
    writeCache(stars);
    return stars;
  } catch {
    return null;
  }
}

function legend(stars) {
  if (stars === null) return "One square for each star it takes.";
  if (stars >= GOAL) return `${plural(stars, "star")}. Goal reached, thank you.`;
  if (stars === 0) return `0 of ${GOAL}. You could be the first.`;
  return `${stars} of ${GOAL}, ${GOAL - stars} to go.`;
}

function render(stars) {
  const filled = stars ?? 0;
  document.getElementById("star-grid").innerHTML = Array.from({ length: GOAL }, (_, index) => {
    const state = index < filled ? "is-filled" : index === filled ? "is-next" : "";
    return `<i class="${state}"></i>`;
  }).join("");
  document.getElementById("star-progress").textContent = legend(stars);
  document.getElementById("star-yours").hidden = filled >= GOAL;
  for (const count of document.querySelectorAll(".star-count")) {
    count.textContent = stars ? stars.toLocaleString() : "";
  }
}

export async function startStars() {
  render(readCache());
  render(await loadStars());
}

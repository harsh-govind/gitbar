import { track } from "./posthog.js";

const REPOSITORY = "https://github.com/harsh-govind/gitbar";

function place(element) {
  if (element.closest(".header")) return "header";
  return element.closest("section[id], footer")?.id || "footer";
}

function linkEvent(link) {
  if (link.href.endsWith("/GitBar.zip")) return "download_clicked";
  if (link.href === REPOSITORY && link.textContent.includes("Star")) return "star_clicked";
  return null;
}

export function startEvents() {
  document.addEventListener("click", ({ target }) => {
    const link = target.closest?.("a");
    const event = link && linkEvent(link);
    if (event) track(event, { place: place(link) });
  });

  for (const command of document.querySelectorAll("[data-copy]")) {
    command.querySelector("button").addEventListener("click", () => {
      const method = command.dataset.copy.startsWith("brew") ? "homebrew" : "source";
      track("install_copied", { method, place: place(command) });
    });
  }

  for (const question of document.querySelectorAll(".faq details")) {
    question.addEventListener("toggle", () => {
      if (!question.open) return;
      track("question_opened", { question: question.querySelector("summary").textContent });
    });
  }

  document.addEventListener("demo", ({ detail }) => track(`demo_${detail}`));
}

function selectText(element) {
  const range = document.createRange();
  range.selectNodeContents(element);
  getSelection().removeAllRanges();
  getSelection().addRange(range);
}

export function startCopyButtons() {
  for (const command of document.querySelectorAll("[data-copy]")) {
    const button = command.querySelector("button");
    button.addEventListener("click", async () => {
      try {
        await navigator.clipboard.writeText(command.dataset.copy);
        button.textContent = "Copied";
      } catch {
        selectText(command.querySelector("code"));
        button.textContent = "Press ⌘C";
      }
      setTimeout(() => {
        button.textContent = "Copy";
      }, 1800);
    });
  }
}

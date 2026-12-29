export function whenIdle(action) {
  const schedule = () => {
    if ("requestIdleCallback" in window) requestIdleCallback(action, { timeout: 4000 });
    else setTimeout(action, 1500);
  };
  if (document.readyState === "complete") schedule();
  else addEventListener("load", schedule, { once: true });
}

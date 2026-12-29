import { LIBRARY, OPTIONS, SITE_HOST, TOKEN } from "./config.js";

export function startPosthog() {
  if (location.hostname !== SITE_HOST || window.posthog) return;
  const queue = [];
  queue._i = [[TOKEN, OPTIONS, "posthog"]];
  queue.__SV = 1;
  window.posthog = queue;

  const script = document.createElement("script");
  script.src = LIBRARY;
  script.async = true;
  script.crossOrigin = "anonymous";
  document.head.append(script);
}

export function track(event, properties = {}) {
  const { posthog } = window;
  if (!posthog) return;
  if (typeof posthog.capture === "function") posthog.capture(event, properties);
  else posthog.push(["capture", event, properties]);
}

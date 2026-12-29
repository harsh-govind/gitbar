import { startEvents } from "./events.js";
import { startPosthog } from "./posthog.js";

startPosthog();
startEvents();

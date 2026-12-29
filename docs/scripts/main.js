import { startClock } from "./clock.js";
import { startConflictDemo } from "./conflict-demo.js";
import { startCopyButtons } from "./copy.js";
import { drawGraph } from "./graph.js";
import { startPanel } from "./panel/panel.js";
import { startReposDemo } from "./repos-demo.js";
import { startStars } from "./stars.js";
import { startTidyDemo } from "./tidy-demo.js";

startClock();
startCopyButtons();
startPanel();
startConflictDemo();
startReposDemo();
startTidyDemo();
drawGraph();
startStars();
import("./analytics/start.js").catch(() => {});

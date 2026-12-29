const context = (old, now, text) => ({ kind: "context", old, now, text });
const added = (now, text) => ({ kind: "add", now, text });
const removed = (old, text) => ({ kind: "del", old, text });

export const FILES = [
  {
    path: "src/forecast.js",
    kind: "M",
    hunk: "@@ -3,8 +3,10 @@",
    lines: [
      context(3, 3, "export function forecast(city) {"),
      removed(4, "  const days = 5;"),
      added(4, "  const days = 7;"),
      added(5, '  console.log("debug", city);'),
      context(5, 6, "  return api.get(city, days);"),
      context(6, 7, "}"),
      context(7, 8, ""),
      context(8, 9, "export function format(t) {"),
      removed(9, '  return t + "C";'),
      added(10, '  return t + " °C";'),
      context(10, 11, "}"),
    ],
  },
  {
    path: "src/units.js",
    kind: "A",
    hunk: "@@ -0,0 +1,4 @@",
    lines: [
      added(1, "// Celsius to Fahrenheit"),
      added(2, "export function toFahrenheit(c) {"),
      added(3, "  return c * 9 / 5 + 32;"),
      added(4, "}"),
    ],
  },
  {
    path: "README.md",
    kind: "M",
    hunk: "@@ -1,2 +1,3 @@",
    lines: [
      context(1, 1, "# Weather"),
      context(2, 2, ""),
      added(3, "Now shows a full week."),
    ],
  },
];

export const COMMITS = [
  { subject: "Cache forecasts for an hour", when: "yesterday" },
  { subject: "Handle cities with no data", when: "2 days ago" },
  { subject: "Initial commit", when: "last week" },
];

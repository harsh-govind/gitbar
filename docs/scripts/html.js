const ENTITIES = { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;" };
const TOKENS =
  /(\/\/.*$)|("[^"]*")|\b(export|function|const|return|import|from|if)\b|\b(\d+)\b/g;

export function escape(text) {
  return text.replace(/[&<>"]/g, (character) => ENTITIES[character]);
}

export function highlight(text) {
  let html = "";
  let end = 0;
  for (const match of text.matchAll(TOKENS)) {
    const kind = match[1] ? "com" : match[2] ? "str" : match[3] ? "key" : "num";
    html += escape(text.slice(end, match.index));
    html += `<span class="t-${kind}">${escape(match[0])}</span>`;
    end = match.index + match[0].length;
  }
  return html + escape(text.slice(end));
}

export function plural(count, word) {
  return `${count} ${word}${count === 1 ? "" : "s"}`;
}

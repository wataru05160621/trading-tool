const languages = [
  {
    name: "MetaTrader MQL",
    parsers: ["mql"],
    extensions: [".mq4", ".mq5"],
    vscodeLanguageIds: ["mq4", "mq5"],
    tmScope: "source.cpp",
    aceMode: "c_cpp",
  },
];

const parsers = {
  mql: {
    parse: (text) => ({ type: "mql-doc", source: text }),
    astFormat: "mql-formatted",
    hasPragma: () => false,
    locStart: () => 0,
    locEnd: (node) => node.source.length,
  },
};

function formatMql(text, options) {
  const normalized = text.replace(/\r\n?/g, "\n");
  const tabWidth = options.tabWidth ?? 4;
  const indentUnit = options.useTabs ? "\t" : " ".repeat(tabWidth);

  const lines = normalized.split("\n");
  const formatted = [];
  let indentLevel = 0;
  let inBlockComment = false;

  for (const line of lines) {
    const trimmedRight = line.replace(/[\t ]+$/u, "");
    const content = trimmedRight.trim();

    if (content.length === 0) {
      formatted.push("");
      continue;
    }

    if (inBlockComment) {
      formatted.push(indentUnit.repeat(indentLevel) + content);
      if (content.includes("*/")) {
        inBlockComment = false;
      }
      continue;
    }

    let lineText = content;

    // Dedent for lines that start with one or more closing braces.
    let closingAtStart = 0;
    while (lineText.charAt(closingAtStart) === "}") {
      indentLevel = Math.max(indentLevel - 1, 0);
      closingAtStart += 1;
    }

    let indentForLine = indentLevel;
    if (lineText.startsWith("#")) {
      indentForLine = 0;
    }

    formatted.push(indentUnit.repeat(indentForLine) + lineText);

    if (lineText.includes("/*") && !lineText.includes("*/")) {
      inBlockComment = true;
    }

    const openCount = (lineText.match(/{/g) || []).length;
    const closeCountTotal = (lineText.match(/}/g) || []).length;
    const closeCount = Math.max(closeCountTotal - closingAtStart, 0);
    indentLevel = Math.max(indentLevel + openCount - closeCount, 0);
  }

  let result = formatted.join("\n");
  if (!result.endsWith("\n")) {
    result += "\n";
  }
  return result;
}

const printers = {
  "mql-formatted": {
    print: (path, options) => formatMql(path.getValue().source, options),
  },
};

module.exports = {
  languages,
  parsers,
  printers,
};

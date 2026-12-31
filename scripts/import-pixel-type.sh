#!/bin/bash
# Copies the Gummy font and the colour palettes out of the Pixel Type library into
# Sources/CustomDock/Generated/PixelTypeData.swift. Pixel Type itself is only read.
# Usage: scripts/import-pixel-type.sh [path to pixel-type]
set -euo pipefail
cd "$(dirname "$0")/.."
SRC="${1:-$HOME/Documents/Abandoned games/pixel-type}"
OUT="$PWD/Sources/CustomDock/Generated/PixelTypeData.swift"
cd "$SRC"
OUT="$OUT" node --input-type=module -e '
import fs from "node:fs";
const { FONTS } = await import("./src/fonts/index.js");
const { PALETTE_LIST } = await import("./src/palettes.js");
const g = FONTS.gummy;
const esc = (ch) => (ch === "\"" ? "\\\"" : ch === "\\" ? "\\\\" : ch);
let out = "// Generated from the Pixel Type library (src/fonts/gummy.js, src/palettes.js). Do not edit by hand.\n";
out += "// Regenerate with scripts/import-pixel-type.sh\n\n";
out += `enum GummyData {\n    static let height = ${g.height}\n    static let body = ${g.body || g.height}\n`;
out += `    static let spacing = ${g.spacing}\n    static let space = ${g.space}\n    static let glyphs: [Character: [String]] = [\n`;
for (const [ch, gl] of Object.entries(g.glyphs)) {
  const rows = gl.rows.map((r) => "\"" + Array.from(r).map((v) => (v ? "#" : ".")).join("") + "\"");
  out += `        "${esc(ch)}": [${rows.join(",")}],\n`;
}
out += "    ]\n}\n\nenum PaletteData {\n    // id, name, bg, fill, fill2, hi, shade, shadow, outline\n    static let all: [[String]] = [\n";
for (const p of PALETTE_LIST) {
  out += "        [" + [p.id, p.name, p.bg, p.fill, p.fill2, p.hi, p.shade, p.shadow, p.outline].map((s) => `"${s}"`).join(", ") + "],\n";
}
out += "    ]\n}\n";
fs.writeFileSync(process.env.OUT, out);
'
echo "Wrote $OUT"

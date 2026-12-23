// Builds a .pptx deck from a JSON outline, for the create-reports skill.
// Usage: node make-deck.cjs <outline.json> <deck.pptx>
// Needs pptxgenjs 3, installed outside the repository and found through NODE_PATH, as SKILL.md says.
'use strict';

const fs = require('fs');
const path = require('path');

function fail(message, code) {
    console.error(message);
    process.exit(code);
}

const [input, output] = process.argv.slice(2);
if (!input || !output) fail('Usage: node make-deck.cjs <outline.json> <deck.pptx>', 2);
if (path.extname(output).toLowerCase() !== '.pptx') fail('The deck must end in .pptx.', 2);

let PptxGenJS;
try {
    PptxGenJS = require('pptxgenjs');
} catch (error) {
    fail('pptxgenjs was not found. Install it outside the repository and set NODE_PATH, as SKILL.md says.', 3);
}

let outline;
try {
    outline = JSON.parse(fs.readFileSync(input, 'utf8'));
} catch (error) {
    fail('Cannot read the outline: ' + error.message, 2);
}
if (typeof outline.title !== 'string' || !Array.isArray(outline.slides)) {
    fail('The outline needs a "title" string and a "slides" array.', 2);
}

const lang = typeof outline.language === 'string' ? outline.language : 'en';
const dark = '1F2937';
const muted = '4B5563';

const pptx = new PptxGenJS();
pptx.layout = 'LAYOUT_WIDE'; // 13.33 x 7.5 inches
pptx.title = outline.title;

const cover = pptx.addSlide();
cover.addText(outline.title, { x: 0.6, y: 2.4, w: 12.1, h: 1.2, fontSize: 36, bold: true, color: dark, lang });
if (outline.subtitle) {
    cover.addText(String(outline.subtitle), { x: 0.6, y: 3.7, w: 12.1, h: 0.8, fontSize: 18, color: muted, lang });
}

for (const item of outline.slides) {
    const slide = pptx.addSlide();
    slide.addText(String(item.title || ''), { x: 0.6, y: 0.4, w: 12.1, h: 0.9, fontSize: 28, bold: true, color: dark, lang });
    const bullets = (Array.isArray(item.bullets) ? item.bullets : []).map((text) => ({
        text: String(text),
        options: { bullet: true, breakLine: true },
    }));
    if (bullets.length > 0) {
        slide.addText(bullets, { x: 0.6, y: 1.5, w: 12.1, h: 5.5, fontSize: 18, color: dark, valign: 'top', fit: 'shrink', lang });
    }
    if (item.notes) slide.addNotes(String(item.notes));
}

pptx.writeFile({ fileName: path.resolve(output) })
    .then((file) => console.log('Wrote ' + file))
    .catch((error) => fail('Cannot write the deck: ' + error.message, 1));

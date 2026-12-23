// Builds a .pptx deck from a JSON outline, for the create-reports skill.
// Usage: node make-deck.cjs <outline.json> <deck.pptx>
// Needs pptxgenjs 3, installed outside the repository and found through NODE_PATH, as SKILL.md says.
// Slide types: bullets (the default), kpis, status, table, chart, timeline and two-column. SKILL.md describes each one.
// Text is sized to fit its box and long content is split over several slides, so nothing overflows.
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

// ---------- Theme ----------

const C = {
    navy: '1E3A5F',
    navyLight: '2B4C77',
    accent: '2563EB',
    accentSoft: 'DBEAFE',
    light: 'F3F4F6',
    border: 'E5E7EB',
    text: '111827',
    muted: '4B5563',
    faint: '9CA3AF',
    white: 'FFFFFF',
    coverText: 'CBD5E1',
    green: '16A34A',
    amber: 'D97706',
    red: 'DC2626',
};
const TONES = { good: C.green, warn: C.amber, bad: C.red, accent: C.accent, neutral: C.navy };
const FONT = typeof outline.font === 'string' && outline.font ? outline.font : 'Segoe UI';
const lang = typeof outline.language === 'string' ? outline.language : 'en';
const es = /^es\b/i.test(lang);

const LABELS = {
    stable: es ? 'Estable' : 'Stable',
    'not-stable': es ? 'No estable' : 'Not stable',
    unknown: es ? 'Desconocido' : 'Unknown',
};
const STATE_TONE = { stable: C.green, 'not-stable': C.red, unknown: C.amber };
const RESULT = {
    pass: { color: C.green, glyph: '\u2713' },
    fail: { color: C.red, glyph: '\u2715' },
    unknown: { color: C.amber, glyph: '?' },
    info: { color: C.accent, glyph: 'i' },
};

// Slide geometry, in inches (LAYOUT_WIDE is 13.33 x 7.5).
const W = 13.333;
const H = 7.5;
const X0 = 0.6;
const CW = W - 2 * X0; // content width
const Y0 = 1.5; // content top
const Y1 = 6.75; // content bottom
const CH = Y1 - Y0;

// ---------- Text fitting ----------

// Average glyph width as a share of the font size. Measured Segoe UI text is about 0.47; the margin keeps estimates safe.
function charWidth(pt, bold) {
    return (pt / 72) * (bold ? 0.55 : 0.5);
}

// Number of lines a text needs in a box of the given width, wrapping on words.
function lineCount(text, widthIn, pt, bold) {
    const perLine = Math.max(1, Math.floor(widthIn / charWidth(pt, bold)));
    let lines = 0;
    for (const paragraph of String(text).split('\n')) {
        let used = 1;
        let current = 0;
        for (const word of paragraph.split(/\s+/).filter(Boolean)) {
            const len = word.length;
            if (current > 0 && current + 1 + len <= perLine) {
                current += 1 + len;
                continue;
            }
            if (current > 0) used += 1;
            used += Math.floor((len - 1) / perLine);
            current = ((len - 1) % perLine) + 1;
        }
        lines += used;
    }
    return lines;
}

function textHeight(text, widthIn, pt, bold, spacing) {
    return (lineCount(text, widthIn, pt, bold) * pt * (spacing || 1.2)) / 72;
}

// Shortens a text with an ellipsis until it fits the given number of lines.
function clampLines(text, widthIn, pt, bold, maxLines) {
    let value = String(text);
    if (lineCount(value, widthIn, pt, bold) <= maxLines) return value;
    const words = value.split(/\s+/);
    while (words.length > 1) {
        words.pop();
        value = words.join(' ').replace(/[,;:.\-\u2013\u2014]+$/, '') + '\u2026';
        if (lineCount(value, widthIn, pt, bold) <= maxLines) return value;
    }
    const perLine = Math.max(2, Math.floor(widthIn / charWidth(pt, bold)) * maxLines);
    return value.slice(0, perLine - 1) + '\u2026';
}

// Largest font size, from max down to min, at which the text fits the box; the text is shortened at min.
function fitText(text, widthIn, heightIn, maxPt, minPt, bold) {
    for (let pt = maxPt; pt >= minPt; pt -= 1) {
        if (textHeight(text, widthIn, pt, bold) <= heightIn) return { text: String(text), pt };
    }
    const maxLines = Math.max(1, Math.floor((heightIn * 72) / (minPt * 1.2)));
    return { text: clampLines(text, widthIn, minPt, bold, maxLines), pt: minPt };
}

function str(value) {
    return value === undefined || value === null ? '' : String(value);
}

function list(value) {
    return Array.isArray(value) ? value : [];
}

function chunk(items, size) {
    const parts = [];
    for (let i = 0; i < items.length; i += size) parts.push(items.slice(i, i + size));
    return parts.length > 0 ? parts : [[]];
}

function partTitle(title, index, count) {
    return count > 1 ? `${title} (${index + 1}/${count})` : title;
}

function toneColor(tone, fallback) {
    return TONES[tone] || fallback;
}

// ---------- Deck and masters ----------

const pptx = new PptxGenJS();
pptx.layout = 'LAYOUT_WIDE';
pptx.title = outline.title;
if (outline.project) pptx.subject = str(outline.project);

const footerText = [outline.project, outline.date].filter(Boolean).map(str).join('  \u00B7  ');

// Shapes get a fill only: without a line option pptxgenjs writes no outline at all.
function box(slide, x, y, w, h, color, extra) {
    slide.addShape(pptx.ShapeType.rect, Object.assign({ x, y, w, h, fill: { color } }, extra || {}));
}

pptx.defineSlideMaster({
    title: 'CONTENT',
    background: { color: C.white },
    objects: [
        { rect: { x: 0, y: 0, w: 0.18, h: H, fill: { color: C.navy } } },
        { rect: { x: X0, y: 1.17, w: 0.9, h: 0.06, fill: { color: C.accent } } },
        { line: { x: X0, y: 6.98, w: CW, h: 0, line: { color: C.border, width: 0.75 } } },
        {
            text: {
                text: footerText,
                options: { x: X0, y: 7.08, w: 9, h: 0.28, fontFace: FONT, fontSize: 10, color: C.faint, margin: 0, valign: 'top' },
            },
        },
    ],
    slideNumber: { x: W - X0 - 0.8, y: 7.08, w: 0.8, h: 0.28, fontFace: FONT, fontSize: 10, color: C.faint, align: 'right', margin: 0 },
});

function addTextBox(slide, text, opts) {
    slide.addText(text, Object.assign({ fontFace: FONT, color: C.text, margin: 0, valign: 'top', lang }, opts));
}

function contentSlide(title, notes) {
    const slide = pptx.addSlide({ masterName: 'CONTENT' });
    const fitted = fitText(title, CW, 0.75, 28, 20, true);
    addTextBox(slide, fitted.text, { x: X0, y: 0.35, w: CW, h: 0.75, fontSize: fitted.pt, bold: true, color: C.navy, valign: 'bottom' });
    if (notes) slide.addNotes(str(notes));
    return slide;
}

// ---------- Cover ----------

function addCover() {
    const slide = pptx.addSlide();
    slide.background = { color: C.navy };
    // Decorative blocks on the right.
    box(slide, 9.2, 0, W - 9.2, H, C.navyLight);
    box(slide, 10.4, 1.4, 2.2, 2.2, C.accent);
    box(slide, 11.3, 2.6, 1.6, 1.6, C.white, { fill: { color: C.white, transparency: 82 } });
    box(slide, 9.8, 4.4, 1.1, 1.1, C.accentSoft, { fill: { color: C.accentSoft, transparency: 75 } });
    // Accent bar beside the title.
    box(slide, X0, 2.0, 0.1, 2.65, C.accent);

    const textW = 8.0;
    if (outline.project) {
        addTextBox(slide, str(outline.project).toUpperCase(), {
            x: 0.95, y: 1.45, w: textW, h: 0.4, fontSize: 14, bold: true, color: C.coverText, charSpacing: 2,
        });
    }
    const title = fitText(outline.title, textW, 1.6, 44, 28, true);
    addTextBox(slide, title.text, { x: 0.95, y: 2.0, w: textW, h: 1.6, fontSize: title.pt, bold: true, color: C.white, valign: 'middle' });
    if (outline.subtitle) {
        const sub = fitText(outline.subtitle, textW, 0.8, 20, 14, false);
        addTextBox(slide, sub.text, { x: 0.95, y: 3.8, w: textW, h: 0.85, fontSize: sub.pt, color: C.coverText });
    }
    if (outline.status && STATE_TONE[outline.status]) {
        const label = str(outline.statusLabel) || LABELS[outline.status];
        slide.addText(label.toUpperCase(), {
            shape: pptx.ShapeType.roundRect, rectRadius: 0.2, x: 0.95, y: 5.0, w: Math.max(2.2, 0.6 + label.length * 0.17), h: 0.55,
            fill: { color: STATE_TONE[outline.status] }, fontFace: FONT, fontSize: 14, bold: true, color: C.white,
            align: 'center', valign: 'middle', margin: 0, charSpacing: 1, lang,
        });
    }
    if (outline.date) {
        addTextBox(slide, str(outline.date), { x: 0.95, y: 6.55, w: textW, h: 0.4, fontSize: 14, color: C.coverText });
    }
}

// ---------- Shared pieces ----------

// A bulleted list in one text box, so PowerPoint wraps and spaces it evenly. The font size is the largest that fits.
// The bullet takes the colour of the paragraph's first run, so each paragraph starts with an empty run in the marker colour.
function drawList(slide, items, area, opts) {
    const o = Object.assign({ maxPt: 20, minPt: 12, marker: C.accent, color: C.text }, opts);
    const indent = 0.4;
    const textW = area.w - indent;
    let texts = items.map(str);
    const gapFor = (pt) => (pt * 0.6) / 72;
    const total = (size, values) => values.reduce((sum, t) => sum + textHeight(t, textW, size, false, 1.2), 0) + gapFor(size) * Math.max(0, values.length - 1);
    let pt = o.maxPt;
    while (pt > o.minPt && total(pt, texts) > area.h) pt -= 1;
    if (total(pt, texts) > area.h) {
        const maxLines = Math.max(1, Math.floor(((area.h - gapFor(pt) * (texts.length - 1)) / texts.length) * 72 / (pt * 1.2)));
        texts = texts.map((t) => clampLines(t, textW, pt, false, maxLines));
    }
    // A short list gets more air between items, up to one line, instead of leaving the space at the bottom.
    const free = area.h - total(pt, texts);
    const spacing = Math.round(pt * 0.6 + (texts.length > 1 ? Math.min(pt * 0.6, (free * 72 * 0.4) / (texts.length - 1)) : 0));
    const runs = [];
    texts.forEach((text, i) => {
        const last = i === texts.length - 1;
        runs.push({
            text: '\u200B',
            options: { color: o.marker, bullet: { characterCode: '25A0', indent: Math.round(indent * 72) }, paraSpaceAfter: last ? 0 : spacing },
        });
        runs.push({ text, options: { color: o.color, breakLine: !last } });
    });
    addTextBox(slide, runs, { x: area.x, y: area.y, w: area.w, h: area.h, fontSize: pt, lineSpacingMultiple: 1.0 });
}

function panel(slide, x, y, w, h, stripe) {
    box(slide, x, y, w, h, C.light, { line: { color: C.border, width: 0.75 } });
    if (stripe) box(slide, x, y, w, 0.08, stripe);
}

// ---------- Slide types ----------

function slideBullets(item) {
    const parts = chunk(list(item.bullets), 6);
    parts.forEach((part, i) => {
        const slide = contentSlide(partTitle(str(item.title), i, parts.length), i === 0 ? item.notes : null);
        let top = Y0 + 0.1;
        if (item.lead && i === 0) {
            const lead = fitText(item.lead, CW, 0.8, 20, 14, false);
            addTextBox(slide, lead.text, { x: X0, y: top, w: CW, h: 0.8, fontSize: lead.pt, color: C.muted });
            top += 1.0;
        }
        if (part.length > 0) drawList(slide, part, { x: X0, y: top, w: CW, h: Y1 - top }, { maxPt: 22 });
    });
}

function slideKpis(item) {
    const parts = chunk(list(item.items), 4);
    parts.forEach((part, i) => {
        const slide = contentSlide(partTitle(str(item.title), i, parts.length), i === 0 ? item.notes : null);
        const bullets = i === 0 ? list(item.bullets).slice(0, 3) : [];
        const n = Math.max(1, part.length);
        const gap = 0.35;
        const w = (CW - gap * (n - 1)) / n;
        const h = bullets.length > 0 ? 2.9 : 3.6;
        const y = bullets.length > 0 ? Y0 + 0.2 : Y0 + 0.7;
        const inner = w - 0.5;
        // Labels share one size: one line each down to 15 pt; a longer label then takes two lines and pushes its detail down.
        let labelPt = 18;
        while (labelPt > 15 && part.some((kpi) => lineCount(str(kpi.label), inner, labelPt, true) > 1)) labelPt -= 1;
        part.forEach((kpi, k) => {
            const x = X0 + k * (w + gap);
            const color = toneColor(kpi.tone, C.accent);
            panel(slide, x, y, w, h, color);
            const value = fitText(str(kpi.value), inner, 1.05, 60, 28, true);
            addTextBox(slide, value.text, {
                x: x + 0.25, y: y + 0.3, w: inner, h: 1.05, fontSize: value.pt, bold: true, color: kpi.tone ? color : C.navy, valign: 'middle',
            });
            // Every card uses the tallest label's height, so the details line up across cards.
            const labelLines = Math.max(1, ...part.map((other) => Math.min(2, lineCount(str(other.label), inner, labelPt, true))));
            const labelH = (labelLines * labelPt * 1.2) / 72;
            addTextBox(slide, clampLines(str(kpi.label), inner, labelPt, true, 2), {
                x: x + 0.25, y: y + 1.4, w: inner, h: labelH + 0.05, fontSize: labelPt, bold: true, color: C.text,
            });
            if (kpi.detail) {
                const detailY = y + 1.4 + labelH + 0.15;
                const detailH = y + h - 0.15 - detailY;
                const detail = fitText(str(kpi.detail), inner, detailH, 14, 10, false);
                addTextBox(slide, detail.text, { x: x + 0.25, y: detailY, w: inner, h: detailH, fontSize: detail.pt, color: C.muted });
            }
        });
        if (bullets.length > 0) {
            const top = y + h + 0.4;
            drawList(slide, bullets, { x: X0, y: top, w: CW, h: Y1 - top }, { maxPt: 18, minPt: 12 });
        }
    });
}

function normaliseReason(reason) {
    if (typeof reason === 'string') return { text: reason, result: 'info' };
    return { text: str(reason && reason.text), result: reason && RESULT[reason.result] ? reason.result : 'info' };
}

function slideStatus(item) {
    const state = STATE_TONE[item.state] ? item.state : 'unknown';
    const color = STATE_TONE[state];
    const label = str(item.label) || LABELS[state];
    const parts = chunk(list(item.reasons).map(normaliseReason), 5);
    parts.forEach((part, i) => {
        const slide = contentSlide(partTitle(str(item.title), i, parts.length), i === 0 ? item.notes : null);
        // Left panel: the badge and an optional summary.
        const panelW = 4.1;
        panel(slide, X0, Y0 + 0.1, panelW, CH - 0.1, color);
        const badge = fitText(label.toUpperCase(), panelW - 0.9, 0.9, 26, 16, true);
        slide.addText(badge.text, {
            shape: pptx.ShapeType.roundRect, rectRadius: 0.25, x: X0 + 0.3, y: Y0 + 0.5, w: panelW - 0.6, h: 1.0,
            fill: { color }, fontFace: FONT, fontSize: badge.pt, bold: true, color: C.white,
            align: 'center', valign: 'middle', margin: 0, charSpacing: 1, lang,
        });
        if (item.summary) {
            const summary = fitText(str(item.summary), panelW - 0.6, CH - 2.1, 18, 12, false);
            addTextBox(slide, summary.text, { x: X0 + 0.3, y: Y0 + 1.85, w: panelW - 0.6, h: CH - 2.1, fontSize: summary.pt, color: C.text });
        }
        // Right side: one row per reason, with a coloured result mark.
        const rx = X0 + panelW + 0.45;
        const rw = W - X0 - rx;
        const rowGap = 0.18;
        const rowH = Math.min(1.1, (CH - 0.1 - rowGap * (part.length - 1)) / Math.max(1, part.length));
        // Few reasons sit in the middle of the side instead of leaving a gap at the bottom.
        const rowsTop = Y0 + 0.1 + Math.max(0, (CH - 0.1 - (part.length * rowH + (part.length - 1) * rowGap)) / 2);
        part.forEach((reason, r) => {
            const y = rowsTop + r * (rowH + rowGap);
            const mark = RESULT[reason.result];
            box(slide, rx, y, rw, rowH, C.white, { line: { color: C.border, width: 0.75 } });
            box(slide, rx, y, 0.07, rowH, mark.color);
            const d = 0.42;
            slide.addText(mark.glyph, {
                shape: pptx.ShapeType.ellipse, x: rx + 0.25, y: y + (rowH - d) / 2, w: d, h: d, fill: { color: mark.color },
                fontFace: FONT, fontSize: 14, bold: true, color: C.white, align: 'center', valign: 'middle', margin: 0,
            });
            const text = fitText(reason.text, rw - 1.1, rowH - 0.16, 17, 11, false);
            addTextBox(slide, text.text, { x: rx + 0.9, y: y + 0.08, w: rw - 1.1, h: rowH - 0.16, fontSize: text.pt, valign: 'middle' });
        });
    });
}

function cellValue(cell) {
    if (cell && typeof cell === 'object') return { text: str(cell.text), tone: cell.tone };
    return { text: str(cell), tone: null };
}

function slideTable(item) {
    const columns = list(item.columns).map(str);
    const rows = list(item.rows).map((row) => list(row).map(cellValue));
    const ncol = Math.max(1, columns.length, ...rows.map((r) => r.length));
    // Column widths: given as relative weights, or from the longest text in each column.
    let weights = list(item.widths).map(Number).filter((n) => n > 0);
    if (weights.length !== ncol) {
        weights = [];
        for (let c = 0; c < ncol; c += 1) {
            const longest = Math.max(str(columns[c]).length, ...rows.map((r) => (r[c] ? r[c].text.length : 0)));
            weights.push(Math.min(60, Math.max(6, longest)));
        }
    }
    const sum = weights.reduce((a, b) => a + b, 0);
    const colW = weights.map((wt) => (CW * wt) / sum);
    const fontSize = ncol > 4 ? 12 : 14;
    const pad = 0.12;
    const parts = chunk(rows, 8);
    parts.forEach((part, i) => {
        const slide = contentSlide(partTitle(str(item.title), i, parts.length), i === 0 ? item.notes : null);
        const hasCaption = !!item.caption && i === parts.length - 1;
        const available = CH - 0.1 - (hasCaption ? 0.6 : 0);
        const header = columns.length > 0 ? [columns.map((text, c) => ({
            text: clampLines(text, colW[c] - 2 * pad, fontSize, true, 1),
            options: { bold: true, color: C.white, fill: { color: C.navy } },
        }))] : [];
        // Each cell gets at most two lines; longer text is shortened.
        const body = part.map((row, r) => {
            const cells = [];
            for (let c = 0; c < ncol; c += 1) {
                const cell = row[c] || { text: '', tone: null };
                const options = { fill: { color: r % 2 === 1 ? C.light : C.white }, color: C.text };
                if (cell.tone && TONES[cell.tone]) Object.assign(options, { color: TONES[cell.tone], bold: true });
                cells.push({ text: clampLines(cell.text, colW[c] - 2 * pad, fontSize, !!cell.tone, 2), options });
            }
            return cells;
        });
        // Rows grow to fill some of the free space when there are few of them, up to 0.7 inches.
        const base = Math.min(0.7, Math.max(0.45, available / (body.length + header.length)));
        const heights = header.map(() => 0.5).concat(body.map((cells) => {
            const lines = Math.max(1, ...cells.map((cell, c) => lineCount(cell.text, colW[c] - 2 * pad, fontSize, false)));
            return Math.max(base, (lines * fontSize * 1.2) / 72 + 0.18);
        }));
        let totalH = heights.reduce((a, b) => a + b, 0);
        if (totalH > available) {
            const k = available / totalH;
            for (let h = 0; h < heights.length; h += 1) heights[h] *= k;
            totalH = available;
        }
        slide.addTable(header.concat(body), {
            x: X0, y: Y0 + 0.1, w: CW, colW, rowH: heights, fontFace: FONT, fontSize, color: C.text, valign: 'middle',
            border: { type: 'solid', pt: 0.75, color: C.border }, margin: [0.04, pad, 0.04, pad], autoPage: false,
        });
        if (hasCaption) {
            const capY = Y0 + 0.1 + totalH + 0.2;
            const cap = fitText(str(item.caption), CW, Y1 - capY, 14, 11, false);
            addTextBox(slide, cap.text, { x: X0, y: capY, w: CW, h: Y1 - capY, fontSize: cap.pt, color: C.muted });
        }
    });
}

function slideChart(item) {
    const slide = contentSlide(str(item.title), item.notes);
    let series = list(item.series).map((s) => ({ name: str(s.name), labels: list(s.labels).map(str), values: list(s.values).map(Number) }));
    if (series.length === 0) {
        series = [{ name: str(item.seriesName || item.title), labels: list(item.labels).map(str), values: list(item.values).map(Number) }];
    }
    const side = list(item.bullets).slice(0, 4);
    const chartW = side.length > 0 ? 7.6 : CW;
    const chartH = CH - 0.1 - (item.caption ? 0.45 : 0);
    const kind = item.chart === 'doughnut' ? 'doughnut' : 'bar';
    const given = list(item.colors).map(str).filter(Boolean);
    const palette = given.length > 0 ? given : [C.accent, C.navy, C.green, C.amber, C.red, C.faint];
    const common = { x: X0, y: Y0 + 0.1, w: chartW, h: chartH };
    if (kind === 'doughnut') {
        slide.addChart(pptx.ChartType.doughnut, series.slice(0, 1), Object.assign(common, {
            chartColors: palette, holeSize: 60, showPercent: false, showValue: true, showLabel: false, showTitle: false,
            dataLabelColor: C.white, dataLabelFontSize: 16, dataLabelFontBold: true, dataLabelFontFace: FONT,
            showLegend: true, legendPos: 'r', legendFontSize: 16, legendFontFace: FONT, legendColor: C.text,
        }));
    } else {
        const longest = Math.max(0, ...series[0].labels.map((l) => l.length));
        slide.addChart(pptx.ChartType.bar, series, Object.assign(common, {
            // One series takes one colour; several series take one colour each.
            chartColors: series.length > 1 ? palette : [palette[0]],
            // Long labels read better on horizontal bars, listed from the top in the outline's order.
            barDir: longest > 12 ? 'bar' : 'col', catAxisOrientation: longest > 12 ? 'maxMin' : 'minMax', barGapWidthPct: 70,
            showValue: true, dataLabelColor: C.text, dataLabelFontSize: 14, dataLabelFontBold: true, dataLabelFontFace: FONT, dataLabelPosition: 'outEnd',
            catAxisLabelColor: C.muted, catAxisLabelFontSize: 13, catAxisLabelFontFace: FONT, catAxisLineShow: true, catAxisLineColor: C.border,
            valAxisHidden: true, valAxisLineShow: false, valGridLine: { style: 'none' }, catGridLine: { style: 'none' },
            showLegend: series.length > 1, legendPos: 'b', legendFontSize: 12, legendFontFace: FONT,
        }));
    }
    if (side.length > 0) {
        const x = X0 + chartW + 0.4;
        const w = W - X0 - x;
        panel(slide, x, Y0 + 0.1, w, CH - 0.1, C.accent);
        drawList(slide, side, { x: x + 0.3, y: Y0 + 0.45, w: w - 0.6, h: CH - 0.75 }, { maxPt: 18, minPt: 11 });
    }
    if (item.caption) {
        addTextBox(slide, clampLines(str(item.caption), chartW, 11, false, 1), { x: X0, y: Y1 - 0.3, w: chartW, h: 0.3, fontSize: 11, color: C.muted });
    }
}

function slideTimeline(item) {
    const parts = chunk(list(item.milestones), 6);
    parts.forEach((part, i) => {
        const slide = contentSlide(partTitle(str(item.title), i, parts.length), i === 0 ? item.notes : null);
        const n = Math.max(1, part.length);
        const slot = CW / n;
        const tw = slot - 0.3;
        const lineY = Y0 + 1.9;
        if (n > 1) slide.addShape(pptx.ShapeType.line, { x: X0 + slot / 2, y: lineY, w: slot * (n - 1), h: 0, line: { color: C.border, width: 3 } });
        // Titles share one size and one height, so the details below them line up.
        let titlePt = 18;
        while (titlePt > 12 && part.some((m) => lineCount(str(m.title), tw, titlePt, true) > 2)) titlePt -= 1;
        const titleLines = Math.max(1, ...part.map((m) => Math.min(2, lineCount(str(m.title), tw, titlePt, true))));
        const titleH = (titleLines * titlePt * 1.2) / 72 + 0.05;
        const detailY = lineY + 0.5 + titleH + 0.15;
        part.forEach((m, k) => {
            const cx = X0 + slot * k + slot / 2;
            const state = m.state === 'done' || m.state === 'current' ? m.state : 'next';
            const color = state === 'done' ? C.green : state === 'current' ? C.accent : C.faint;
            const d = state === 'current' ? 0.5 : 0.38;
            slide.addShape(pptx.ShapeType.ellipse, Object.assign(
                { x: cx - d / 2, y: lineY - d / 2, w: d, h: d, fill: { color: state === 'next' ? C.white : color } },
                state === 'next' ? { line: { color, width: 2.5 } } : {},
            ));
            const date = fitText(str(m.date), tw, 0.4, 15, 10, true);
            addTextBox(slide, date.text, { x: cx - tw / 2, y: lineY - 0.85, w: tw, h: 0.4, fontSize: date.pt, bold: true, color, align: 'center', valign: 'bottom' });
            addTextBox(slide, clampLines(str(m.title), tw, titlePt, true, 2), {
                x: cx - tw / 2, y: lineY + 0.5, w: tw, h: titleH, fontSize: titlePt, bold: true, color: C.text, align: 'center',
            });
            if (m.detail) {
                const detail = fitText(str(m.detail), tw, Y1 - detailY, 14, 10, false);
                addTextBox(slide, detail.text, { x: cx - tw / 2, y: detailY, w: tw, h: Y1 - detailY, fontSize: detail.pt, color: C.muted, align: 'center' });
            }
        });
    });
}

function slideTwoColumn(item) {
    const left = item.left || {};
    const right = item.right || {};
    const lb = list(left.bullets);
    const rb = list(right.bullets);
    const count = Math.max(1, Math.ceil(lb.length / 6), Math.ceil(rb.length / 6));
    for (let i = 0; i < count; i += 1) {
        const slide = contentSlide(partTitle(str(item.title), i, count), i === 0 ? item.notes : null);
        const gap = 0.4;
        const w = (CW - gap) / 2;
        [[left, lb, C.green], [right, rb, C.accent]].forEach(([col, bullets, fallback], k) => {
            const x = X0 + k * (w + gap);
            const color = toneColor(col.tone, fallback);
            panel(slide, x, Y0 + 0.1, w, CH - 0.1, null);
            box(slide, x, Y0 + 0.1, w, 0.7, color);
            const head = fitText(str(col.title), w - 0.5, 0.5, 20, 14, true);
            addTextBox(slide, head.text, { x: x + 0.25, y: Y0 + 0.2, w: w - 0.5, h: 0.5, fontSize: head.pt, bold: true, color: C.white, valign: 'middle' });
            const part = bullets.slice(i * 6, i * 6 + 6);
            if (part.length > 0) drawList(slide, part, { x: x + 0.3, y: Y0 + 1.1, w: w - 0.6, h: CH - 1.3 }, { maxPt: 18, minPt: 11, marker: color });
        });
    }
}

const BUILDERS = {
    bullets: slideBullets,
    kpis: slideKpis,
    status: slideStatus,
    table: slideTable,
    chart: slideChart,
    timeline: slideTimeline,
    'two-column': slideTwoColumn,
};

outline.slides.forEach((item, index) => {
    const type = item && item.type ? String(item.type) : 'bullets';
    if (!BUILDERS[type]) fail(`Slide ${index + 1} has an unknown type "${type}". Use one of: ${Object.keys(BUILDERS).join(', ')}.`, 2);
});

addCover();
for (const item of outline.slides) BUILDERS[item.type ? String(item.type) : 'bullets'](item);

pptx.writeFile({ fileName: path.resolve(output) })
    .then((file) => console.log('Wrote ' + file))
    .catch((error) => fail('Cannot write the deck: ' + error.message, 1));

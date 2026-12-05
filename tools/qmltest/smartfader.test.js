// [AI-generated text, Claude (Anthropic) — start]
// Cutlab 1.33.48: Smart Fader / Auto DJ transitions (Lui: the outgoing track
// is never cut, it stays at full up to the middle and fades to the end, and
// everything the transition touched comes back when it is over).
// [AI-generated text, Claude (Anthropic) — end]
"use strict";
const { load, check, near, report } = require("./harness");

const file = process.argv[2] || "res/qml/Cutlab/SmartFader.qml";

function setup(style) {
    const t = load(file, { config: { "[Cutlab]transition_style": String(style) } });
    const { root, ids } = t;
    t.cfx1 = { faderAmount: 0 };
    t.cfx2 = { faderAmount: 0 };
    root.cfx1 = t.cfx1;
    root.cfx2 = t.cfx2;
    ids.low1Control.value = 1;
    ids.low2Control.value = 1;
    ids.filter1.value = 0.5;
    ids.filter2.value = 0.5;
    ids.loaded1.value = 1;
    ids.loaded2.value = 1;
    ids.play1.value = 1;
    ids.play2.value = 1;
    ids.bpm1.value = 120;
    ids.bpm2.value = 124;
    ids.fileBpm1.value = 120;
    ids.fileBpm2.value = 124;
    ids.xMode.value = 1;
    ids.xCurve.value = 0.7;
    ids.xCalibration.value = 0.3;
    ids.crossfader.value = -1;
    root.lastPosition = -1;
    root.engage();
    return t;
}

// From one end to the other; calls back with the progress of the incoming deck
function sweep(t, from, to, steps, each) {
    for (let i = 1; i <= steps; i++) {
        const pos = from + (to - from) * i / steps;
        t.ids.crossfader.value = pos;
        t.root.moved(pos);
        if (each) {
            each(i / steps, pos);
        }
    }
}

for (const style of [1, 2]) {
    const t = setup(style);
    const { root, ids } = t;
    check(ids.xMode.value === 0, `style ${style}: engage sets the additive curve`);
    let lastFilter = -1;
    sweep(t, -1, 1, 200, p => {
        if (p < 0.999) {
            // Deck 1 goes out, deck 2 comes in
            if (p <= 0.5) {
                check(near(ids.low1Control.value, 1), `style ${style}: outgoing bass at full up to the middle (p=${p}, low=${ids.low1Control.value})`);
            } else {
                check(near(ids.low1Control.value, (1 - p) * 2), `style ${style}: outgoing bass fades after the middle (p=${p})`);
            }
            check(near(ids.low2Control.value, Math.min(1, p * 2)), `style ${style}: incoming bass comes up by the middle (p=${p})`);
            check(ids.low1Control.value > 0, `style ${style}: outgoing bass never cut before the end (p=${p})`);
            if (style === 2) {
                check(ids.filter1.value <= 0.8 + 1e-9, `style 2: filter never past 0.8 (p=${p}, ${ids.filter1.value})`);
                check(ids.filter1.value >= lastFilter - 1e-9, `style 2: filter only opens (p=${p})`);
                lastFilter = ids.filter1.value;
            } else {
                check(near(ids.filter1.value, 0.5), `style 1: filter untouched (p=${p})`);
            }
            check(t.cfx2.faderAmount === 0, `style ${style}: no effect on the incoming deck`);
        }
    });
    check(root.finished, `style ${style}: the transition finishes at the end`);
    check(near(ids.low1Control.value, 1), `style ${style}: outgoing bass back after the transition (${ids.low1Control.value})`);
    check(near(ids.filter1.value, 0.5), `style ${style}: outgoing filter back after the transition (${ids.filter1.value})`);
    check(t.cfx1.faderAmount === 0, `style ${style}: outgoing effect off after the transition`);
    check(near(ids.low2Control.value, 1), `style ${style}: incoming bass at full after the transition`);
    check(ids.play1.value === 1, `style ${style}: the outgoing deck is never stopped`);
    root.release();
    check(ids.xMode.value === 1 && near(ids.xCurve.value, 0.7) && near(ids.xCalibration.value, 0.3),
        `style ${style}: release puts the crossfader curve back`);
}

// "Corte" (3) is gone: a saved 3 and Variado never cut
for (const saved of [0, 3]) {
    for (let run = 0; run < 30; run++) {
        const t = setup(saved);
        sweep(t, -1, 1, 50);
        check(t.root.style === 1 || t.root.style === 2, `saved ${saved}: style ${t.root.style} is blend or filter`);
        check(near(t.ids.low1Control.value, 1), `saved ${saved}: outgoing bass back`);
    }
}

// An EQ moved by hand between transitions stays
{
    const t = setup(1);
    const { root, ids } = t;
    sweep(t, -1, 1, 100);
    ids.low2Control.value = 0.6;   // deck 2 plays now, its bass down by hand
    ids.low1Control.value = 0.9;
    sweep(t, 1, -1, 100, p => {
        if (p <= 0.5 && p < 0.999) {
            check(near(ids.low2Control.value, 0.6), `hand EQ: outgoing deck 2 keeps 0.6 up to the middle (p=${p}, ${ids.low2Control.value})`);
        }
    });
    check(near(ids.low2Control.value, 0.6), `hand EQ: deck 2 back to 0.6 (${ids.low2Control.value})`);
    check(near(ids.low1Control.value, 0.9), `hand EQ: deck 1 ends at its 0.9 (${ids.low1Control.value})`);
    root.release();
    check(near(ids.low2Control.value, 0.6) && near(ids.low1Control.value, 0.9), "hand EQ: release keeps the hand EQ");
}

// Turning back halfway: nothing left half done
{
    const t = setup(2);
    const { root, ids } = t;
    sweep(t, -1, 0.2, 60);
    sweep(t, 0.2, -1, 60);
    for (const k of ["low1Control", "low2Control", "filter1", "filter2"]) {
        check(Number.isFinite(ids[k].value) && ids[k].value >= 0 && ids[k].value <= 1, `turn back: ${k} in range (${ids[k].value})`);
    }
    check(near(ids.filter2.value, 0.5), `turn back: deck 2 filter back (${ids.filter2.value})`);
    check(near(ids.low1Control.value, 1), `turn back: deck 1 bass at full (${ids.low1Control.value})`);
    root.release();
    check(near(ids.low1Control.value, 1) && near(ids.low2Control.value, 1), "turn back: release leaves both basses at full");
    check(near(ids.filter1.value, 0.5) && near(ids.filter2.value, 0.5), "turn back: release leaves both filters centered");
}

// Release in the middle of a transition puts everything back
{
    const t = setup(2);
    const { root, ids } = t;
    sweep(t, -1, 0.3, 60);
    root.release();
    check(near(ids.low1Control.value, 1) && near(ids.low2Control.value, 1), "release halfway: basses back");
    check(near(ids.filter1.value, 0.5), `release halfway: filter back (${ids.filter1.value})`);
    check(t.cfx1.faderAmount === 0 && t.cfx2.faderAmount === 0, "release halfway: effects off");
}

// Tempo: the incoming deck takes the outgoing BPM (or double / half)
{
    const t = setup(1);
    check(t.root.matchBpm(124, 120) === 120, "matchBpm: close tempo");
    check(t.root.matchBpm(85, 170) === 85, "matchBpm: half time");
    check(t.root.matchBpm(170, 85) === 170, "matchBpm: double time");
    check(t.root.matchBpm(100, 140) === 0, "matchBpm: too far, untouched");
}

process.exit(report("SmartFader") ? 1 : 0);

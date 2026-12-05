// [AI-generated text, Claude (Anthropic) — start]
// Cutlab 1.33.48: a small harness to test the JavaScript logic of a QML
// component without Qt. It takes the functions and simple properties of the
// root item, turns every `id:` child (ControlProxy, Timer, ...) into a plain
// object with a `value`, and runs them with node. It does not run bindings or
// signal handlers: a test calls the functions and checks the controls.
// [AI-generated text, Claude (Anthropic) — end]
"use strict";
const fs = require("fs");

function matchBrace(src, open) {
    let depth = 0;
    let inStr = null;
    for (let i = open; i < src.length; i++) {
        const c = src[i];
        if (inStr) {
            if (c === "\\") { i++; continue; }
            if (c === inStr) inStr = null;
            continue;
        }
        if (c === '"' || c === "'" || c === "`") { inStr = c; continue; }
        if (c === "/" && src[i + 1] === "/") { i = src.indexOf("\n", i); continue; }
        if (c === "{") depth++;
        else if (c === "}") { depth--; if (depth === 0) return i; }
    }
    throw new Error("unbalanced braces");
}

function load(file, options = {}) {
    const src = fs.readFileSync(file, "utf8");
    const config = Object.assign({}, options.config || {});
    const ids = {};
    // Children with an id: a plain object (value 0, timers with start/stop)
    const idRe = /^\s+id:\s*(\w+)\s*$/gm;
    let m;
    while ((m = idRe.exec(src))) {
        const name = m[1];
        if (name === "root") continue;
        ids[name] = {
            value: 0,
            running: false,
            start() { this.running = true; },
            stop() { this.running = false; },
            restart() { this.running = true; },
        };
    }
    Object.assign(ids, options.ids || {});
    const root = {};
    // Root level properties with a literal value (4 spaces in)
    const propRe = /^    (?:readonly\s+)?property\s+\w+\s+(\w+):\s*(true|false|-?[\d.]+|"[^"]*"|null)\s*$/gm;
    while ((m = propRe.exec(src))) {
        root[m[1]] = JSON.parse(m[2]);
    }
    Object.assign(root, options.props || {});
    const Mixxx = {
        Application: {
            configValue: (g, k, d) => (g + k in config ? config[g + k] : d),
            setConfigValue: (g, k, v) => { config[g + k] = String(v); },
        },
        Config: options.mixxxConfig || {},
        Cutlab: options.cutlab || {},
    };
    const scope = Object.assign({ root, Mixxx, Qt: { callLater: f => f() } }, ids);
    // Root level functions (4 spaces in)
    const fnRe = /^    function (\w+)\s*\(([^)]*)\)\s*\{/gm;
    while ((m = fnRe.exec(src))) {
        const open = src.indexOf("{", m.index + m[0].length - 1);
        const close = matchBrace(src, open);
        const body = src.slice(open + 1, close);
        const make = new Function("scope", `with (scope) { return function ${m[1]}(${m[2]}) {${body}}; }`);
        root[m[1]] = make(scope);
    }
    return { root, ids, config };
}

let failures = 0;
let passes = 0;
function check(cond, message) {
    if (cond) {
        passes++;
    } else {
        failures++;
        console.log("  FAIL " + message);
    }
}
function near(a, b, eps = 1e-6) {
    return Math.abs(a - b) <= eps;
}
function report(name) {
    console.log(`${name}: ${passes} ok, ${failures} failed`);
    return failures;
}
module.exports = { load, check, near, report };

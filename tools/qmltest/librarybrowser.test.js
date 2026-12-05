// [AI-generated text, Claude (Anthropic) — start]
// Cutlab 1.33.48: the library is not filled again every time it opens to
// load a track (Lui), but it is when the page or the search changed.
// [AI-generated text, Claude (Anthropic) — end]
"use strict";
const { load, check, report } = require("./harness");

const file = process.argv[2] || "res/qml/Cutlab/LibraryBrowser.qml";
const calls = { search: 0, activate: 0, folders: 0 };
const cutlab = {
    suggestions: () => [],
    missingAnalysis: () => 0,
    analysisFailed: 0,
    queueCount: () => 0,
    queueSeconds: () => 0,
    musicFolders: () => { calls.folders++; return [{ name: "Music", path: "/m", count: 3 }]; },
    genres: () => [],
    storageVolumes: () => [],
    fuzzyTrackIds: () => [],
    scanning: false,
};
const t = load(file, { cutlab });
const { root, ids } = t;
ids.searchField.text = "";
ids.trackView.positionViewAtBeginning = () => {};
root.readLoaded = () => {};
root.refreshSuggestions = () => {};
root.closeRequested = () => {};
const tracklist = {
    search: () => { calls.search++; },
    sortById: () => {},
};
root.sidebar = { activate: () => { calls.activate++; } };
Object.defineProperty(root, "tracklist", { get: () => tracklist });
Object.defineProperty(root, "page", { get: () => (root.pages.length > 0 ? root.pages[root.pages.length - 1] : null) });
Object.defineProperty(root, "searchingAll", { get: () => false });
root.pages = [];
Object.defineProperty(root, "sourceRows", { get: () => [{ kind: "all" }] });
root.pickSource = () => root.push({ node: { valid: true }, showTracks: true, filter: "" });

function reset() {
    calls.search = 0;
    calls.activate = 0;
}

// First open: fills
root.open("[Channel1]");
check(calls.search > 0 && calls.activate > 0, "first open fills the list");
const shown = root.page;

// Load a track (close) and open again: left as it is
reset();
root.close();
ids.searchField.text = "";
root.open("[Channel2]");
check(calls.search === 0, `reopen on the same page: no search (${calls.search})`);
check(calls.activate === 0, `reopen on the same page: no activation (${calls.activate})`);
check(root.page === shown, "reopen keeps the page");

// The search changed while closed: fills
reset();
ids.searchField.text = "funk";
root.open("[Channel1]");
check(calls.search > 0, "a different search fills again");

// Another page on top: fills
reset();
ids.searchField.text = "funk";
root.pages = root.pages.concat([{ node: { valid: true }, showTracks: true, filter: "genre:soul" }]);
root.open("[Channel1]");
check(calls.search > 0, "a different page fills again");

// Same again: nothing
reset();
root.open("[Channel1]");
check(calls.search === 0 && calls.activate === 0, "and then nothing again");

// A scan that ended: fills again (what onScanChanged sets)
reset();
root.shownQuery = "\u0000";
root.open("[Channel1]");
check(calls.search > 0, "after a scan it fills again");

// The source column only changes when its lists change
const before = root.folderRows;
root.open("[Channel1]");
check(root.folderRows === before, "same folders: the list is not replaced");
cutlab.musicFolders = () => [{ name: "Music", path: "/m", count: 4 }];
root.open("[Channel1]");
check(root.folderRows !== before && root.folderRows[0].count === 4, "changed folders: the list is replaced");

process.exit(report("LibraryBrowser") ? 1 : 0);

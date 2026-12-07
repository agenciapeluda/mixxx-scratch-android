import "../Library" as LibraryComponent
import "../Library/Streaming" as StreamingComponent
import Mixxx 1.0 as Mixxx
import QtQml.Models
import QtQuick
import QtQuick.Controls

// The library, as in the designs "Horizontal · biblioteca con BROWSE y LOAD"
// and "Vertical · biblioteca".
// Sideways: both decks reduced on top; your folders, genres and more on the
// left; the search, "compatibles", the order, the suggestions for the
// playing deck and the tracks on the right; what the controller does below.
// Upright: one column with the sections as chips and LOAD A / B at the
// bottom.
// The browse knob moves in the column it is in (SHIFT + BROWSE changes the
// column), a press goes into the folder or back out, LOAD loads and closes.
Rectangle {
    id: root

    // The deck or sampler that gets the track, empty for the next free deck
    property string targetGroup: ""
    // 0 local music, 1 streaming
    property int source: 0
    // 0 your folders, 1 genres, 2 playlists, 3 Auto DJ queue, 4 history
    property int section: 0
    property var pages: []
    readonly property var page: pages.length > 0 ? pages[pages.length - 1] : null
    readonly property var sidebar: sourceTree.sidebar()
    readonly property var tracklist: sidebar ? sidebar.tracklist : null
    readonly property bool wide: width > height
    // [AI-generated text, Claude (Anthropic) — start]
    // Cutlab 1.33.12: the library on the grid of the prototype: left column
    // 30 → 246, right 253 → 861, from 7 under the header to 7 above the
    // bottom; tabs on the row of the lower pads (44)
    // Off on the tablet (the library docked under the decks keeps its own)
    property bool gridAllowed: true
    readonly property bool grid: wide && !typing && gridAllowed
    // 1.33.13 (prototype): the queue and the history are numbered, and the
    // history has no suggestions
    readonly property bool numbered: grid && page !== null && page !== undefined && page.showTracks === true && (page.queue === true || section === 4)
    function g(v) {
        return Math.round(v * root.dp);
    }
    // [AI-generated text, Claude (Anthropic) — end]
    // [AI-generated text, Claude (Anthropic) — start]
    // Cutlab 1.33.8: sideways the layout follows the grid of the main
    // screen, drawn for 891 dp wide (S23 Ultra); dp scales it to the screen
    readonly property real dp: wide ? width / 891 : 1
    // The tab at the bottom left: 0 folders (and genres), 1 lists, 2 queue,
    // 3 history
    readonly property int tab: section === 2 ? 1 : section === 3 ? 2 : section === 4 ? 3 : 0
    // Typing a search with the keyboard up: the keyboard no longer opens
    // full screen, it covers the bottom; the decks, the left column and the
    // suggestions step aside so the search and its results fit above it
    readonly property real keyboardOverlap: {
        if (!Qt.inputMethod.visible) {
            return 0;
        }
        const keyboard = Qt.inputMethod.keyboardRectangle;
        if (keyboard.height <= 0) {
            return 0;
        }
        const bottom = root.mapToItem(null, 0, root.height).y;
        return Math.max(0, Math.min(root.height * 0.7, bottom - keyboard.y));
    }
    readonly property bool typing: wide && searchField.activeFocus && keyboardOverlap > 0
    // [AI-generated text, Claude (Anthropic) — end]
    readonly property real u: wide ? Math.max(0.6, Math.min(width / 1284, height / 600)) : Math.max(0.8, Math.min(1.15, width / 390))
    // The track picked with the controller's browse knob or a tap
    property int selectedRow: -1
    // Where the browse knob is: 0 the sources on the left, 1 the tracks,
    // 2 the suggestions
    property int focusColumn: 1
    property int selectedSuggestion: 0
    readonly property bool focusSuggestions: focusColumn === 2
    // The deck the suggestions and "compatibles" are for: the one playing,
    // else deck A
    readonly property string playingGroup: play2.value > 0 && play1.value <= 0 ? "[Channel2]" : "[Channel1]"
    readonly property string otherGroup: playingGroup === "[Channel1]" ? "[Channel2]" : "[Channel1]"
    // [AI-generated text, Claude (Anthropic) — start]
    // Cutlab 1.32.0: what the list compares with ("CON B", BPM/key, the
    // suggestions, "compatibles"): the other deck of the one the track goes
    // to. Choosing for A compares with B. If that deck is empty, the one
    // playing. Up to 1.31 it was always the one playing ("VS. DECK A" while
    // choosing for A).
    // [AI-generated text, Claude (Anthropic) — end]
    readonly property string versusGroup: {
        const target = root.targetGroup !== "" ? root.targetGroup : root.otherGroup;
        const other = target === "[Channel2]" ? "[Channel1]" : "[Channel2]";
        const url = other === "[Channel1]" ? root.loadedUrlA : root.loadedUrlB;
        return url !== "" ? other : root.playingGroup;
    }
    property var suggestions: []
    // [AI-generated text, Claude (Anthropic) — start]
    // Cutlab 1.33.12: the lists and the sessions live in the left column
    // (prototype); the right shows the tracks of the one picked. leftParents:
    // the sidebar nodes whose children are listed on the left; leftPicked:
    // the label of the one open
    property var leftParents: []
    property string leftPicked: ""
    property real queueSeconds: 0
    function openFirstChild() {
        for (const parent of root.leftParents) {
            if (root.sidebar.rowCount(parent) > 0) {
                const child = root.sidebar.index(0, 0, parent);
                root.leftPicked = root.labelOf(child);
                root.openNode(child);
                return;
            }
        }
    }
    function queueText() {
        const minutes = Math.round(root.queueSeconds / 60);
        if (minutes <= 0) {
            return "";
        }
        return minutes >= 60 ? qsTr("%1 h %2 min").arg(Math.floor(minutes / 60)).arg(minutes % 60) : qsTr("%1 min").arg(minutes);
    }
    // [AI-generated text, Claude (Anthropic) — end]
    property var folderRows: []
    property var genreRows: []
    // MicroSD cards and USB drives plugged in
    property var volumes: []
    // The source picked on the left (its key) and under the knob there
    property string currentSource: "all"
    property int selectedSource: 0
    // How the tracks are sorted: a TrackModel::SortColumnId
    // (1 artist, 2 title, 13 duration, 15 BPM, 17 added, 20 key, 31 played)
    property int sortId: parseInt(Mixxx.Application.configValue("[Cutlab]", "library_sort", "17"))
    property bool sortAscending: Mixxx.Application.configValue("[Cutlab]", "library_sort_asc", "0") === "1"
    readonly property var sortNames: ({1: qsTr("Artista"), 2: qsTr("Título"), 13: qsTr("Duración"), 15: qsTr("BPM"), 17: qsTr("Agregados"), 20: qsTr("Tonalidad"), 31: qsTr("Tocados")})
    // Only the tracks near the tempo and in a key that mixes with the deck
    // that is playing
    property bool compatible: false
    // What "compatibles" compares with, taken when it is turned on: it does
    // not change by itself while it is on (a deck starting to play would
    // filter the list again)
    property string compatGroup: "[Channel1]"
    property real compatBpm: 0
    property string compatKey: ""
    function freezeCompatible() {
        root.compatGroup = root.versusGroup;
        root.compatBpm = root.versusGroup === "[Channel2]" ? bpm2.value : bpm1.value;
        root.compatKey = Mixxx.Cutlab.deckKey(root.versusGroup);
    }
    property int missing: 0
    property int failedAnalysis: 0
    readonly property string versusKey: {
        // Again when a key changes
        keyA.value;
        keyB.value;
        return Mixxx.Cutlab.deckKey(root.versusGroup);
    }
    // Playlists and crates holding the picked track
    readonly property var pickedLists: root.selectedRow >= 0 ? Mixxx.Cutlab.listsContaining(root.urlAt(root.selectedRow)) : []

    // Cutlab 1.32.0: a genre of Mixxx.Cutlab.genres() as an entry: its
    // filter (tags and folders of the genre) and its subgenres
    function genreSource(genre) {
        return {kind: "genre", key: "genre:" + genre.name, name: genre.name === "" ? qsTr("Sin género") : genre.name, genre: genre.name, count: genre.count, filter: genre.filter, subgenres: genre.subgenres || []};
    }
    // The entries on the left, in the order the knob goes through them
    readonly property var sourceRows: {
        const rows = [{kind: "all", key: "all", name: qsTr("Todas las canciones")}];
        for (const folder of root.folderRows) {
            rows.push({kind: "folder", key: "folder:" + folder.path, name: folder.name, count: folder.count, path: folder.path});
        }
        for (const genre of root.genreRows) {
            rows.push(root.genreSource(genre));
        }
        // Cutlab 1.33.8: the drives before the lists, so the folders tab
        // shows a run of this list from its start
        for (const volume of root.volumes) {
            rows.push({kind: "volume", key: "volume:" + volume.path, name: volume.name, path: volume.path});
        }
        rows.push({kind: "lists", key: "lists", name: qsTr("Listas y cajas")});
        rows.push({kind: "queue", key: "queue", name: qsTr("Cola")});
        rows.push({kind: "history", key: "history", name: qsTr("Recientes")});
        return rows;
    }

    signal closeRequested
    signal settingsRequested
    signal autoDJRequested
    signal foldersRequested

    // 1.33.13 (grid): the header of the main screen stays in sight above the
    // library (prototype): the top 56 is see-through
    color: root.grid ? "transparent" : Style.background

    // [AI-generated text, Claude (Anthropic) — start]
    Rectangle {
        visible: root.grid
        y: root.g(56)
        width: parent.width
        height: parent.height - y
        color: Style.background
        // Taps on the library never fall through to the decks
        MouseArea {
            anchors.fill: parent
        }
    }
    // The deck a track goes to: its header framed in its color
    // 1.33.26 (Lui): gone, it looked bad (AI-generated, Claude)
    Item {
        visible: false
        z: 20
        x: root.defaultGroup() === "[Channel1]" ? root.g(30) : root.width - root.g(30 + 384)
        width: root.g(384)
        height: root.g(56)
        clip: true

        Rectangle {
            y: -root.g(10)
            width: parent.width
            height: parent.height + root.g(10)
            radius: root.g(9)
            color: "transparent"
            border.width: 2
            border.color: Style.deckColor(root.defaultGroup())
        }
    }
    // [AI-generated text, Claude (Anthropic) — end]

    // [AI-generated text, Claude (Anthropic) — start]
    // Cutlab 1.33.51 (Lui, REV1): the LOAD of a controller that opens the
    // library must not also load the pick. The library only loads from
    // LOAD once it has been on screen this long.
    property double shownAt: 0
    readonly property int loadArmMs: 500
    function loadArmed(what) {
        const age = Date.now() - root.shownAt;
        const armed = root.visible && root.shownAt > 0 && age >= root.loadArmMs;
        console.info("CUTLAB-LOAD", what, "visible", root.visible, "shown ms ago", root.visible ? age : -1, armed ? "-> loads" : "-> ignored");
        return armed;
    }
    // [AI-generated text, Claude (Anthropic) — end]
    // [AI-generated text, Claude (Anthropic)] if it is already on screen when
    // it is created, onVisibleChanged never fires: arm it from the start.
    Component.onCompleted: {
        if (root.visible) {
            root.shownAt = Date.now() - root.loadArmMs;
        }
    }
    onVisibleChanged: {
        if (visible) {
            root.shownAt = Date.now();
        } else {
            root.shownAt = 0;
        }
        if (!visible) {
            searchField.focus = false;
            Qt.inputMethod.hide();
        }
    }

    function fs(px) {
        return Math.max(9, Math.round(px * root.u));
    }
    function refreshSuggestions() {
        root.suggestions = Mixxx.Cutlab.suggestions(root.versusGroup, 12);
        root.selectedSuggestion = 0;
    }
    function loadUrl(url, group) {
        if (!url || url.toString() === "") {
            return;
        }
        root.lastLoadedUrl = url.toString();
        if (group && group !== "") {
            Mixxx.PlayerManager.getPlayer(group).loadTrackFromLocationUrl(url, false);
        } else {
            Mixxx.PlayerManager.loadLocationUrlIntoNextAvailableDeck(url, false);
        }
        root.close();
    }

    function open(group) {
        // Cutlab 1.32.1: always the music of the phone
        root.source = 0;
        root.targetGroup = group || "";
        root.visible = true;
        root.readLoaded();
        root.refreshSuggestions();
        root.missing = Mixxx.Cutlab.missingAnalysis();
        root.failedAnalysis = Mixxx.Cutlab.analysisFailed;
        queueCount.count = Mixxx.Cutlab.queueCount();
        root.queueSeconds = Mixxx.Cutlab.queueSeconds();
        root.focusColumn = 1;
        if (root.pages.length === 0) {
            root.pickSource(root.sourceRows[0]);
        } else if (root.page !== root.shownPage || !root.tracklist
                || root.queryText() !== root.shownQuery) {
            // Bring back the tracks of the page on top
            root.activatePage(root.page);
        }
        // 1.33.48: the lists of other sources (folders, genres, volumes)
        // after the panel is on screen (AI-generated, Claude)
        // Set only when they changed: a new list rebuilds the source column
        Qt.callLater(() => {
            const same = (a, b) => JSON.stringify(a) === JSON.stringify(b);
            const folders = Mixxx.Cutlab.musicFolders();
            if (!same(folders, root.folderRows)) {
                root.folderRows = folders;
            }
            const genres = Mixxx.Cutlab.genres();
            if (!same(genres, root.genreRows)) {
                root.genreRows = genres;
            }
            const volumes = Mixxx.Cutlab.storageVolumes();
            if (!same(volumes, root.volumes)) {
                root.volumes = volumes;
            }
        });
    }
    // [AI-generated text, Claude (Anthropic) — start]
    // 1.33.48 (Lui): the library was built again every time it opened to
    // load a track: the page was activated once more and its query ran
    // three times (now, a frame later and 250 ms later), and each time the
    // list was emptied and filled again (rows and covers redrawn). What
    // is on screen is remembered; opening again on the same page with the
    // same query leaves the list as it is (it still updates by itself when
    // tracks change).
    // [AI-generated text, Claude (Anthropic) — end]
    property var shownPage: null
    property string shownQuery: "\u0000"
    // A scan that ends may have brought tracks: the next open fills again
    Connections {
        target: Mixxx.Cutlab
        function onScanChanged() {
            if (!Mixxx.Cutlab.scanning) {
                root.shownQuery = "\u0000";
            }
        }
    }

    function close() {
        searchField.text = "";
        root.closeRequested();
    }

    // The top level node of the sidebar with this icon name
    function featureIndex(iconName) {
        if (!root.sidebar) {
            return null;
        }
        const rows = root.sidebar.rowCount();
        for (let row = 0; row < rows; ++row) {
            const index = root.sidebar.index(row, 0);
            // SidebarModel::IconNameRole
            if (root.sidebar.data(index, Qt.UserRole + 1) === iconName) {
                return index;
            }
        }
        return null;
    }
    function labelOf(index) {
        const label = index && root.sidebar ? root.sidebar.data(index, Qt.DisplayRole) : "";
        return label ? label.toString() : "";
    }
    // The tracks of a page: its node, then its search. The search goes
    // again once the new track list is in place, so a genre or a folder
    // always filters (it could stay on the whole library)
    function activatePage(page) {
        if (!page) {
            return;
        }
        if (page.node && page.node.valid) {
            root.sidebar.activate(page.node);
        }
        if (page.showTracks) {
            root.refreshQuery();
            Qt.callLater(root.refreshQuery);
            searchSettle.restart();
        }
    }
    Timer {
        id: searchSettle

        interval: 250
        onTriggered: {
            root.refreshQuery();
            root.restorePick();
        }
    }
    function push(page) {
        // 1.33.48: on the stack first, so the query that runs now already
        // has this page's filter (it ran with the page below and only the
        // run 250 ms later got it right) (AI-generated, Claude)
        root.pages = root.pages.concat([page]);
        root.activatePage(page);
        trackView.positionViewAtBeginning();
    }
    function back() {
        if (root.pages.length <= 1) {
            root.close();
            return;
        }
        root.pages = root.pages.slice(0, root.pages.length - 1);
        root.activatePage(root.page);
    }
    // A source on the left: all, a folder, a genre, the lists, the queue
    // or the history
    function pickSource(row) {
        if (!row) {
            return;
        }
        root.currentSource = row.key;
        root.selectedSource = Math.max(0, root.sourceRows.findIndex(r => r.key === row.key));
        root.pages = [];
        switch (row.kind) {
        case "all":
            root.section = 0;
            // Cutlab 1.32.0: upright there is no list of folders on the
            // left: they go above the tracks
            root.push({title: row.name, parents: [], node: root.featureIndex("tracks"), showTracks: true, filter: "",
                       subfolders: root.wide ? [] : root.folderRows});
            break;
        case "folder":
            root.section = 0;
            root.push({title: row.name, parents: [], node: root.featureIndex("tracks"), showTracks: true, filter: "location:\"" + row.path + "/\"",
                       subfolders: Mixxx.Cutlab.subFolders(row.path)});
            break;
        case "volume":
            // Into the library the first time, then like a folder
            Mixxx.Cutlab.addFolder(row.path);
            root.section = 0;
            root.push({title: row.name, parents: [], node: root.featureIndex("tracks"), showTracks: true, filter: "location:\"" + row.path + "/\"",
                       subfolders: Mixxx.Cutlab.subFolders(row.path)});
            break;
        case "genre":
            // Cutlab 1.32.0: the subgenres above the tracks of the genre
            root.section = 1;
            root.push({title: row.name, parents: [], node: root.featureIndex("tracks"), showTracks: true,
                       filter: row.filter !== undefined ? row.filter : "genre:\"" + row.genre + "\"",
                       subgenres: row.subgenres || []});
            break;
        case "lists": {
            root.section = 2;
            const parents = ["playlist", "crates", "rekordbox", "enginedj", "recordings"]
                .map(name => root.featureIndex(name))
                .filter(index => index !== null);
            root.push({title: row.name, parents: parents, node: null, showTracks: false});
            // 1.33.12: on the left, and the first list opens on the right
            root.leftParents = parents;
            root.leftPicked = "";
            if (root.wide) {
                Qt.callLater(root.openFirstChild);
            }
            break;
        }
        case "queue":
            root.section = 3;
            root.push({title: row.name, parents: [], node: root.featureIndex("autodj"), showTracks: true, queue: true});
            break;
        case "history": {
            root.section = 4;
            const history = root.featureIndex("history");
            root.push({title: row.name, parents: history ? [history] : [], node: null, showTracks: false});
            root.leftParents = history ? [history] : [];
            root.leftPicked = "";
            if (root.wide) {
                Qt.callLater(root.openFirstChild);
            }
            break;
        }
        }
    }
    // The chips of the upright layout
    function showSection(section) {
        const kinds = ["all", "genre", "lists", "queue", "history"];
        if (section >= kinds.length) {
            const volume = root.volumes[section - kinds.length];
            root.pickSource(root.sourceRows.find(row => volume && row.key === "volume:" + volume.path));
            root.section = section;
            return;
        }
        if (section === 1) {
            root.pages = [];
            root.section = 1;
            root.currentSource = "genres";
            root.push({title: qsTr("Géneros"), parents: [], node: null, showTracks: false, genres: true});
            return;
        }
        root.pickSource(root.sourceRows.find(row => row.kind === kinds[section]));
    }
    // A playlist, crate or history session was tapped
    function openNode(index) {
        root.push({
            title: root.labelOf(index),
            parents: [],
            node: index,
            showTracks: true
        });
        root.focusColumn = 1;
    }

    function urlAt(row) {
        return root.tracklist ? root.tracklist.getUrl(row) : "";
    }
    function urlOf(group) {
        const player = Mixxx.PlayerManager.getPlayer(group);
        return player && player.currentTrack ? player.currentTrack.trackLocationUrl.toString() : "";
    }
    // The deck a track goes to without saying: the one asked for, else the
    // one that isn't playing
    function defaultGroup() {
        return root.targetGroup !== "" ? root.targetGroup : root.otherGroup;
    }
    // The cover of a track: the deck asked for, else the one not playing;
    // none playing, A; both, the one the crossfader turns down
    function freeGroup() {
        if (root.targetGroup !== "") {
            return root.targetGroup;
        }
        const a = play1.value > 0;
        const b = play2.value > 0;
        if (a && !b) {
            return "[Channel2]";
        }
        if (b && !a) {
            return "[Channel1]";
        }
        if (a && b) {
            return crossfader.value > 0 ? "[Channel1]" : "[Channel2]";
        }
        return "[Channel1]";
    }
    // [AI-generated text, Claude (Anthropic) — start]
    // 1.33.13: AUTO DJ lit and the "SIGUE" row of the queue
    Mixxx.ControlProxy {
        id: autoDjOn

        group: "[AutoDJ]"
        key: "enabled"
    }
    // [AI-generated text, Claude (Anthropic) — end]
    Mixxx.ControlProxy {
        id: crossfader

        group: "[Master]"
        key: "crossfader"
    }
    // What is on the decks, for the rows (read when the library opens and
    // after a load)
    property string loadedUrlA: ""
    property string loadedUrlB: ""
    function readLoaded() {
        root.loadedUrlA = root.urlOf("[Channel1]");
        root.loadedUrlB = root.urlOf("[Channel2]");
    }
    // [AI-generated text, Claude (Anthropic) — start]
    // Cutlab 1.32.0: the decks whose track comes from the folder `path`
    // (or a folder inside it), for the A/B marks of the folders
    // [AI-generated text, Claude (Anthropic) — end]
    function localPath(url) {
        return url === "" ? "" : decodeURIComponent(url.toString().replace(/^file:\/\//, ""));
    }
    // [AI-generated text, Claude (Anthropic) — start]
    // Cutlab 1.33.8: a tab at the bottom left (sideways)
    // 0 folders, 1 lists, 2 queue, 3 history
    // [AI-generated text, Claude (Anthropic) — end]
    function pickTab(tab) {
        const kinds = ["all", "lists", "queue", "history"];
        root.pickSource(root.sourceRows.find(row => row.kind === kinds[tab]));
        root.focusColumn = 1;
    }
    // The folder of a track, opened as a page
    function openFolderOf(url) {
        const path = root.localPath(url.toString());
        const folder = path.substring(0, path.lastIndexOf("/"));
        if (folder === "") {
            return;
        }
        root.pickSource({kind: "folder", key: "folder:" + folder, path: folder, name: folder.split("/").pop()});
    }
    function decksFrom(path) {
        if (!path) {
            return [];
        }
        const prefix = path.endsWith("/") ? path : path + "/";
        const decks = [];
        if (root.localPath(root.loadedUrlA).startsWith(prefix)) {
            decks.push("[Channel1]");
        }
        if (root.localPath(root.loadedUrlB).startsWith(prefix)) {
            decks.push("[Channel2]");
        }
        return decks;
    }
    // The track loaded last from here: coming back, the list stands on it
    property string lastLoadedUrl: ""
    function restorePick() {
        if (root.lastLoadedUrl === "" || !root.tracklist || !trackView.model) {
            return;
        }
        const count = trackView.count;
        for (let i = 0; i < count; ++i) {
            if (root.urlAt(i).toString() === root.lastLoadedUrl) {
                root.selectedRow = i;
                trackView.positionViewAtIndex(i, ListView.Center);
                return;
            }
        }
    }
    // [AI-generated text, Claude (Anthropic) — start]
    // 1.31: LOAD of a controller with the library closed loads the track
    // picked last in the library into its deck. False when none is picked.
    function loadPicked(group) {
        if (!root.page || !root.page.showTracks || !root.tracklist || root.selectedRow < 0 ||
                root.selectedRow >= trackView.count) {
            return false;
        }
        if (root.urlAt(root.selectedRow).toString() === "") {
            return false;
        }
        root.load(root.selectedRow, group);
        return true;
    }
    // 1.31: the browse knob opened the library: the same turn moves the
    // pick, once the list is up (opening refreshes it)
    property int pendingMove: 0
    function knobMoveAfterOpen(offset) {
        root.pendingMove += offset;
        pendingMoveTimer.restart();
    }
    Timer {
        id: pendingMoveTimer

        interval: 250
        onTriggered: {
            const offset = root.pendingMove;
            root.pendingMove = 0;
            if (!root.visible || offset === 0 || !root.page || !root.page.showTracks || trackView.count <= 0) {
                return;
            }
            // From the pick, or from the top when there is none
            const from = root.selectedRow < 0 ? (offset > 0 ? -1 : trackView.count) : root.selectedRow;
            root.selectedRow = Math.max(0, Math.min(trackView.count - 1, from + offset));
            trackView.positionViewAtIndex(root.selectedRow, ListView.Contain);
        }
    }
    // [AI-generated text, Claude (Anthropic) — end]
    function load(row, group) {
        const url = root.urlAt(row);
        if (url.toString() === "") {
            return;
        }
        root.lastLoadedUrl = url.toString();
        if (group && group !== "") {
            Mixxx.PlayerManager.getPlayer(group).loadTrackFromLocationUrl(url, false);
        } else {
            Mixxx.PlayerManager.loadLocationUrlIntoNextAvailableDeck(url, false);
        }
        root.close();
    }

    // The search of the page, "compatibles" and the typed text together,
    // then the sorting
    function queryText() {
        const parts = [];
        if (root.compatible) {
            if (root.compatBpm > 0) {
                parts.push("~bpm:" + root.compatBpm.toFixed(1));
            }
            if (root.compatKey !== "") {
                parts.push("~key:" + root.compatKey);
            }
        }
        // 1.32.8: in the whole library, by likeness: the tracks that look
        // like the search, each one with the filters of «Compatibles»
        if (root.searchingAll) {
            const ids = Mixxx.Cutlab.fuzzyTrackIds(searchField.text.trim(), 400);
            if (ids.length === 0) {
                return "id:-1";
            }
            return ids.map(id => ["id:" + id].concat(parts).join(" ")).join(" | ");
        }
        if (searchField.text.trim() !== "") {
            parts.push(searchField.text.trim());
        }
        // Cutlab 1.32.0: a filter with alternatives ("a | b", a genre) gets
        // the rest on each one: the search has no parentheses
        const filter = root.page && root.page.filter ? root.page.filter : "";
        if (filter === "") {
            return parts.join(" ");
        }
        return filter.split(" | ").map(alternative => [alternative].concat(parts).join(" ")).join(" | ");
    }
    function refreshQuery() {
        if (!root.tracklist) {
            return;
        }
        const query = root.queryText();
        root.tracklist.search(query);
        root.tracklist.sortById(root.sortId, root.sortAscending);
        root.selectedRow = -1;
        root.shownPage = root.page;
        root.shownQuery = query;
    }
    function setSort(id, ascending) {
        root.sortId = id;
        root.sortAscending = ascending;
        Mixxx.Application.setConfigValue("[Cutlab]", "library_sort", id.toString());
        Mixxx.Application.setConfigValue("[Cutlab]", "library_sort_asc", ascending ? "1" : "0");
        if (root.tracklist) {
            root.tracklist.sortById(id, ascending);
        }
        trackView.positionViewAtBeginning();
    }
    function applySearch() {
        if (!root.tracklist) {
            return;
        }
        if (!root.page || !root.page.showTracks
                || (root.searchingAll && root.page.node !== root.featureIndex("tracks"))) {
            root.pickSource(root.sourceRows[0]);
            return;
        }
        root.refreshQuery();
    }
    // A press of the browse knob: into the source on the left, back out of
    // the tracks
    function browsePress() {
        if (root.menuOpen) {
            Mixxx.Cutlab.sendKey(Qt.Key_Return);
            return;
        }
        if (root.focusColumn === 0) {
            root.pickSource(root.sourceRows[root.selectedSource]);
            root.focusColumn = 1;
        } else if (root.focusColumn === 1 && root.page && !root.page.showTracks) {
            // A list of playlists or sessions: into the first one
            return;
        } else {
            root.focusColumn = 0;
        }
    }
    // SHIFT + BROWSE: sources, tracks, suggestions
    function nextColumn() {
        root.focusColumn = (root.focusColumn + 1) % (root.suggestions.length > 0 ? 3 : 2);
        if (!root.wide && root.focusColumn === 0) {
            root.focusColumn = 1;
        }
    }

    Mixxx.ControlProxy {
        id: play1

        group: "[Channel1]"
        key: "play_latched"
    }
    Mixxx.ControlProxy {
        id: play2

        group: "[Channel2]"
        key: "play_latched"
    }
    Mixxx.ControlProxy {
        id: bpm1

        group: "[Channel1]"
        key: "bpm"
    }
    Mixxx.ControlProxy {
        id: bpm2

        group: "[Channel2]"
        key: "bpm"
    }
    Mixxx.ControlProxy {
        id: keyA

        group: "[Channel1]"
        key: "key"
    }
    Mixxx.ControlProxy {
        id: keyB

        group: "[Channel2]"
        key: "key"
    }

    // ---- The queue, playlists and crates ----
    // Playlists and crates for "Agregar a…"
    property var allLists: []
    // The menus were opened from the controller: the knob moves in them and
    // new lists get a name by themselves (no keyboard)
    property bool knobMenu: false
    readonly property bool menuOpen: trackMenu.opened || addMenu.opened || sortMenu.opened || moreMenu.opened

    function toast(text) {
        toastText.text = text;
        toastBox.visible = true;
        toastTimer.restart();
    }
    // The track the menu or the controller is about: a suggestion or a row
    function pickedUrl() {
        if (root.focusColumn === 2 && root.suggestions.length > 0) {
            return root.suggestions[root.selectedSuggestion].url;
        }
        return root.selectedRow >= 0 ? root.urlAt(root.selectedRow) : "";
    }
    function refreshQueue() {
        queueCount.count = Mixxx.Cutlab.queueCount();
        if (root.page && root.page.queue) {
            root.refreshQuery();
        }
    }
    function addToQueue(url, top) {
        if (!url || url.toString() === "") {
            root.toast(qsTr("Elegí un tema primero: girá BROWSE o tocalo."));
            return;
        }
        if (Mixxx.Cutlab.addToQueue(url, top)) {
            root.refreshQueue();
            root.toast(top ? qsTr("Va primero en la cola") : qsTr("Agregado a la cola · %1 temas").arg(queueCount.count));
        } else {
            root.toast(qsTr("Ese tema no está en tu biblioteca: no puede ir a la cola."));
        }
    }
    function fillQueue() {
        const group = root.playingGroup;
        const before = Mixxx.Cutlab.queueCount();
        const loadedTrack = Mixxx.PlayerManager.getPlayer(group) ? Mixxx.PlayerManager.getPlayer(group).currentTrack : null;
        if (before === 0 && !loadedTrack) {
            root.toast(qsTr("Cargá un tema en un deck: la cola se arma a partir de él."));
            return;
        }
        const added = Mixxx.Cutlab.fillQueue(group, 10);
        root.refreshQueue();
        if (added > 0) {
            root.toast(qsTr("Sumé %1 temas que pegan (BPM, tono, sin repetir artista)").arg(added));
        } else {
            root.toast(qsTr("No encontré más temas que peguen: falta analizar BPM y tono, o ya están todos en la cola."));
        }
    }
    function openTrackMenu(row, fromKnob) {
        if (row < 0) {
            root.toast(qsTr("Elegí un tema primero: girá BROWSE o tocalo."));
            return;
        }
        root.knobMenu = fromKnob;
        if (fromKnob) {
            trackMenu.track = null;
        }
        trackMenu.row = row;
        trackMenu.url = root.urlAt(row);
        if (fromKnob) {
            trackMenu.popup(root, (root.width - trackMenu.width) / 2, Math.round(root.height * 0.18));
        } else {
            trackMenu.popup();
        }
    }
    function openAddMenu() {
        root.allLists = Mixxx.Cutlab.lists();
        addMenu.url = trackMenu.url;
        addMenu.popup(root, (root.width - addMenu.width) / 2, Math.round(root.height * 0.12));
    }
    function addToList(list, url) {
        if (Mixxx.Cutlab.addToList(list.kind, list.id, url)) {
            root.toast(qsTr("Agregado a «%1»").arg(list.name));
        } else {
            root.toast(qsTr("No se pudo agregar a «%1»").arg(list.name));
        }
    }
    // A new playlist or crate; with a track, it goes in. From the controller
    // it is named by the date, on the screen it asks for a name
    function newList(kind, url) {
        if (root.knobMenu) {
            const name = (kind === "crate" ? qsTr("Caja %1") : qsTr("Lista %1")).arg(Qt.formatDateTime(new Date(), "dd/MM HH:mm"));
            root.createList(kind, name, url);
            return;
        }
        nameDialog.kind = kind;
        nameDialog.url = url || "";
        nameField.text = "";
        nameDialog.open();
    }
    function createList(kind, name, url) {
        const id = Mixxx.Cutlab.createList(kind, name);
        if (id < 0) {
            root.toast(qsTr("No se pudo crear"));
            return;
        }
        const lists = Mixxx.Cutlab.lists();
        const made = lists.find(l => l.kind === kind && l.id === id);
        const shown = made ? made.name : name;
        if (url && url.toString() !== "") {
            Mixxx.Cutlab.addToList(kind, id, url);
            root.toast(qsTr("Creé «%1» con el tema").arg(shown));
        } else {
            root.toast(kind === "crate" ? qsTr("Creé la caja «%1»").arg(shown) : qsTr("Creé la lista «%1»").arg(shown));
        }
    }

    // The quick keys of the controllers: the picked track to the queue, and
    // its menu (queue, playlists, crates)
    Mixxx.ControlProxy {
        group: "[Cutlab]"
        key: "queue_add"
        onValueChanged: {
            if (value > 0 && root.visible && !root.menuOpen) {
                root.addToQueue(root.pickedUrl(), false);
            }
        }
    }
    Mixxx.ControlProxy {
        group: "[Cutlab]"
        key: "track_menu"
        onValueChanged: {
            if (value <= 0 || !root.visible || root.menuOpen) {
                return;
            }
            if (root.focusColumn === 2 && root.suggestions.length > 0) {
                root.toast(qsTr("Las sugerencias van a la cola con SHIFT + BROWSE"));
                return;
            }
            root.openTrackMenu(root.selectedRow, true);
        }
    }

    // A scan is over: new folders, genres and tracks
    Connections {
        target: Mixxx.Cutlab

        // Cutlab 1.32.0: another source of the genre or the suggestions
        function onGenreSourceChanged() {
            root.genreRows = Mixxx.Cutlab.genres();
            root.refreshSuggestions();
        }
        function onSuggestFromChanged() {
            root.refreshSuggestions();
        }

        function onLibraryScanned() {
            root.missing = Mixxx.Cutlab.missingAnalysis();
            root.folderRows = Mixxx.Cutlab.musicFolders();
            root.genreRows = Mixxx.Cutlab.genres();
            if (root.visible && root.page && root.page.showTracks) {
                root.refreshQuery();
            }
        }
        // While a scan runs the tracks show up as they are added, unless
        // the list is being browsed (a refresh would move it)
        function onLibraryGrew() {
            if (root.visible && root.page && root.page.showTracks && root.selectedRow < 0 &&
                    trackView.atYBeginning && !trackView.moving) {
                root.refreshQuery();
            }
        }
    }

    LibraryComponent.SourceTree {
        id: sourceTree
    }

    // The controller's browse knob
    LibraryComponent.Control {
        enabled: root.visible && root.source === 0

        onMoveVertical: offset => {
            if (root.menuOpen) {
                for (let i = 0; i < Math.min(8, Math.abs(offset)); ++i) {
                    Mixxx.Cutlab.sendKey(offset > 0 ? Qt.Key_Down : Qt.Key_Up);
                }
                return;
            }
            if (root.focusColumn === 2 && root.suggestions.length > 0) {
                root.selectedSuggestion = Math.max(0, Math.min(root.suggestions.length - 1, root.selectedSuggestion + offset));
                suggestionView.positionViewAtIndex(root.selectedSuggestion, ListView.Contain);
                return;
            }
            if (root.focusColumn === 0) {
                root.selectedSource = Math.max(0, Math.min(root.sourceRows.length - 1, root.selectedSource + offset));
                sourceList.positionViewAtIndex(root.selectedSource, ListView.Contain);
                return;
            }
            if (!root.page || !root.page.showTracks) {
                return;
            }
            root.selectedRow = Math.max(0, Math.min(trackView.count - 1, root.selectedRow + offset));
            trackView.positionViewAtIndex(root.selectedRow, ListView.Contain);
        }
        onLoadSelectedTrack: (group, play) => {
            if (root.menuOpen) {
                Mixxx.Cutlab.sendKey(Qt.Key_Return);
                return;
            }
            if (!root.loadArmed("LOAD " + group)) {
                return;
            }
            if (root.focusColumn === 0) {
                root.browsePress();
            } else if (root.focusColumn === 2 && root.suggestions.length > 0) {
                root.loadUrl(root.suggestions[root.selectedSuggestion].url, group);
            } else if (root.selectedRow >= 0) {
                root.load(root.selectedRow, group);
            }
        }
        onLoadSelectedTrackIntoNextAvailableDeck: play => {
            if (root.menuOpen) {
                Mixxx.Cutlab.sendKey(Qt.Key_Return);
                return;
            }
            if (!root.loadArmed("LOAD next deck")) {
                return;
            }
            if (root.focusColumn === 2 && root.suggestions.length > 0) {
                root.loadUrl(root.suggestions[root.selectedSuggestion].url, "");
            } else if (root.selectedRow >= 0) {
                root.load(root.selectedRow, "");
            }
        }
    }
    // SHIFT + browse on the controllers changes the column
    Mixxx.ControlProxy {
        group: "[Cutlab]"
        key: "browse_suggestions"
        onValueChanged: {
            if (value > 0 && root.visible) {
                root.nextColumn();
            }
        }
    }

    // ===== Top: the decks, reduced (sideways) or the title (upright) =====
    Rectangle {
        id: topBar

        width: parent.width
        height: root.typing ? 0 : (root.wide ? Math.round(56 * root.dp) : Math.round(68 * root.u))
        // 1.33.13: in the grid the header of the decks shows through
        // 1.33.26 (Lui): back to the old one in the grid too: each deck with
        // its track, BPM and SONANDO / PARADO (AI-generated, Claude)
        visible: height > 0
        clip: true
        color: root.wide ? Style.panel : Style.background

        // Sideways: both decks
        Row {
            visible: root.wide
            anchors.verticalCenter: parent.verticalCenter
            x: Math.round(14 * root.u)
            width: parent.width - 2 * x - closeButton.width - 8
            spacing: Math.round(12 * root.u)

            Repeater {
                model: ["[Channel1]", "[Channel2]"]

                Item {
                    id: miniDeck

                    required property string modelData
                    readonly property var player: Mixxx.PlayerManager.getPlayer(modelData)
                    readonly property var track: player ? player.currentTrack : null
                    readonly property bool playing: modelData === "[Channel1]" ? play1.value > 0 : play2.value > 0

                    width: (parent.width - parent.spacing) / 2
                    height: Math.round(28 * root.u)

                    Row {
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: Math.round(10 * root.u)

                        Rectangle {
                            anchors.verticalCenter: parent.verticalCenter
                            width: miniLetter.implicitWidth + 12
                            height: miniLetter.implicitHeight + 2
                            radius: 4
                            color: Style.deckColor(miniDeck.modelData)

                            Text {
                                id: miniLetter

                                anchors.centerIn: parent
                                color: Style.background
                                font.family: Style.mono
                                font.weight: Style.weightBold
                                font.pixelSize: root.fs(11)
                                text: Style.deckLetter(miniDeck.modelData)
                            }
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            width: Math.min(implicitWidth, miniDeck.width * 0.45)
                            elide: Text.ElideRight
                            color: Style.text
                            font.family: Style.font
                            font.weight: Style.weightStrong
                            font.pixelSize: root.fs(14)
                            text: miniDeck.track && miniDeck.track.title ? miniDeck.track.title : qsTr("Sin tema")
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            color: Style.text
                            font.family: Style.mono
                            font.weight: Style.weightBold
                            font.pixelSize: root.fs(14)
                            text: (miniDeck.modelData === "[Channel1]" ? bpm1.value : bpm2.value) > 0 ? (miniDeck.modelData === "[Channel1]" ? bpm1.value : bpm2.value).toFixed(1) : ""
                        }
                        // Cutlab 1.33.8: the state right by its deck (it sat at
                        // the far end, next to the other deck)
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            color: miniDeck.playing ? Style.ok : Style.textSecondary
                            font.family: Style.font
                            font.weight: Style.weightBold
                            font.pixelSize: root.fs(10)
                            text: miniDeck.playing ? qsTr("● SONANDO") : qsTr("PARADO")
                        }
                    }
                    // Cutlab 1.33.8: the deck the track goes to gets a frame
                    // of its color (CARGAR EN, below)
                    Rectangle {
                        anchors.fill: parent
                        anchors.margins: -Math.round(4 * root.dp)
                        radius: Math.round(8 * root.dp)
                        color: "transparent"
                        border.width: 2
                        border.color: Style.deckColor(miniDeck.modelData)
                        // 1.33.25 (Lui): no frame; the deck it goes to is
                        // said by CARGAR EN alone (AI-generated, Claude)
                        visible: false
                    }
                }
            }
        }

        // Upright: back, where you are, search
        CLButton {
            id: backButton

            visible: !root.wide
            x: 12
            anchors.verticalCenter: parent.verticalCenter
            width: 44
            height: 44
            radius: Style.radiusControl
            icon: "back"
            iconSize: 18
            fillColor: "transparent"
            onClicked: root.pages.length > 1 ? root.back() : root.close()
        }
        Column {
            visible: !root.wide
            anchors.left: backButton.right
            anchors.leftMargin: Style.spaceSm
            anchors.right: closeButton.left
            anchors.rightMargin: Style.spaceSm
            anchors.verticalCenter: parent.verticalCenter

            Text {
                color: Style.textSecondary
                font.family: Style.font
                font.weight: Style.weightStrong
                font.pixelSize: Style.textLabel
                text: root.section === 0 ? qsTr("Tus carpetas") : root.section === 1 ? qsTr("Géneros") : root.section === 2 ? qsTr("Listas") : root.section === 3 ? qsTr("Cola") : root.section === 4 ? qsTr("Recientes") : qsTr("MicroSD o pendrive")
            }
            Text {
                width: parent.width
                elide: Text.ElideRight
                color: Style.text
                font.family: Style.font
                font.weight: Style.weightBold
                font.pixelSize: Style.textTitle
                text: root.page ? root.page.title : ""
            }
        }
        CLButton {
            id: closeButton

            anchors.right: parent.right
            anchors.rightMargin: root.wide ? 8 : 12
            anchors.verticalCenter: parent.verticalCenter
            width: Math.max(52, Math.round(52 * root.u))
            height: width
            radius: Style.radiusPanel
            icon: root.wide ? "close" : "more"
            iconSize: width * 0.46
            bordered: !root.wide
            fillColor: "transparent"
            onClicked: root.wide ? root.close() : moreMenu.popup(closeButton, 0, closeButton.height)
        }
        Rectangle {
            anchors.bottom: parent.bottom
            width: parent.width
            height: 1
            color: Qt.rgba(1, 1, 1, 0.07)
            visible: root.wide
        }
    }

    // ===== Left: the sources (sideways) =====
    Rectangle {
        id: sourcesPane

        anchors.top: topBar.bottom
        anchors.topMargin: root.grid ? root.g(7) : 0
        anchors.bottom: root.grid ? parent.bottom : hints.top
        anchors.bottomMargin: root.grid ? root.g(7) : 0
        x: root.grid ? root.g(30) : 0
        // Cutlab 1.33.8: the column of the grid (216 dp); gone while typing
        width: root.wide && !root.typing ? Math.round(216 * root.dp) : 0
        visible: root.wide && root.source === 0 && !root.typing
        // 1.33.12: the panel is only the list part (the tabs sit apart)
        color: "transparent"

        Rectangle {
            id: sourcesPanel

            width: parent.width
            height: parent.height - tabBar.height - root.g(7)
            radius: root.g(9)
            color: Style.panel
        }

        ListView {
            id: sourceList

            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: sourcesPanel.bottom
            anchors.margins: root.g(6)
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            // Cutlab 1.33.8: the folders tab lists folders, genres and
            // drives; lists, queue and history have their own tab below
            visible: root.tab === 0
            model: root.tab === 0 ? root.sourceRows.filter(row => row.kind !== "lists" && row.kind !== "queue" && row.kind !== "history") : []
            spacing: 2

            delegate: Item {
                id: sourceItem

                required property var modelData
                required property int index
                // A title above the first folder, genre and "more" entry
                readonly property string title: index === 0 ? qsTr("TUS CARPETAS")
                    : modelData.kind === "genre" && root.sourceRows[index - 1].kind !== "genre" ? qsTr("POR GÉNERO") : ""

                width: sourceList.width
                height: (title !== "" ? sourceTitle.height : 0) + sourceRow.height

                Text {
                    id: sourceTitle

                    visible: sourceItem.title !== ""
                    leftPadding: Math.round(10 * root.u)
                    topPadding: sourceItem.index === 0 ? Math.round(4 * root.u) : Math.round(14 * root.u)
                    bottomPadding: Math.round(4 * root.u)
                    color: Style.textSecondary
                    font.family: Style.font
                    font.weight: Style.weightStrong
                    font.pixelSize: root.fs(11)
                    font.letterSpacing: 0.7
                    text: sourceItem.title
                }

            Rectangle {
                id: sourceRow

                readonly property var modelData: sourceItem.modelData
                readonly property int index: sourceItem.index
                readonly property bool current: root.currentSource === modelData.key
                readonly property bool knob: root.focusColumn === 0 && root.selectedSource === index

                anchors.bottom: parent.bottom
                width: sourceList.width
                height: Math.round(38 * root.u)
                radius: Math.round(8 * root.u)
                color: current ? Style.neutralDark : (sourceMouse.pressed ? Style.raised : "transparent")
                border.width: knob ? 2 : 0
                border.color: current ? Style.white : Style.neutral

                Row {
                    x: Math.round(10 * root.u)
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - 2 * x
                    spacing: Math.round(8 * root.u)

                    Image {
                        anchors.verticalCenter: parent.verticalCenter
                        width: Math.round(16 * root.u)
                        height: width
                        visible: sourceRow.modelData.kind === "folder" || sourceRow.modelData.kind === "all" || sourceRow.modelData.kind === "volume"
                        source: sourceRow.modelData.kind === "all" ? "icons/note.svg" : "icons/folder.svg"
                        sourceSize.width: 32
                        sourceSize.height: 32
                        opacity: sourceRow.current ? 1 : 0.6
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - countText.width - deckMarks.width - Math.round(24 * root.u)
                        elide: Text.ElideRight
                        color: sourceRow.current ? Style.white : Style.text
                        font.family: Style.font
                        font.weight: sourceRow.current ? Style.weightStrong : Style.weightMedium
                        font.pixelSize: root.fs(14)
                        text: sourceRow.modelData.kind === "queue" && queueCount.count > 0 ? qsTr("Cola · %1").arg(queueCount.count) : sourceRow.modelData.name
                    }
                }
                // Cutlab 1.32.0: A / B on the folder the track of a deck
                // comes from
                Row {
                    id: deckMarks

                    readonly property var decks: sourceRow.modelData.kind === "folder" || sourceRow.modelData.kind === "volume"
                        ? root.decksFrom(sourceRow.modelData.path) : []

                    anchors.right: countText.left
                    anchors.rightMargin: decks.length > 0 ? Math.round(8 * root.u) : 0
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: Math.round(3 * root.u)

                    Repeater {
                        model: deckMarks.decks

                        Rectangle {
                            required property string modelData

                            width: Math.round(18 * root.u)
                            height: width
                            color: Style.deckColor(modelData)

                            Text {
                                anchors.centerIn: parent
                                color: "#0b0a16"
                                font.family: Style.font
                                font.weight: Style.weightBold
                                font.pixelSize: root.fs(11)
                                text: Style.deckLetter(parent.modelData)
                            }
                        }
                    }
                }
                Text {
                    id: countText

                    anchors.right: parent.right
                    anchors.rightMargin: Math.round(10 * root.u)
                    anchors.verticalCenter: parent.verticalCenter
                    color: sourceRow.current ? Style.white : Style.textSecondary
                    opacity: sourceRow.current ? 0.8 : 1
                    font.family: Style.mono
                    font.weight: Style.weightMedium
                    font.pixelSize: root.fs(12)
                    text: sourceRow.modelData.count !== undefined ? String(sourceRow.modelData.count) : ""
                }
                MouseArea {
                    id: sourceMouse

                    anchors.fill: parent
                    onClicked: {
                        root.pickSource(sourceRow.modelData);
                        root.focusColumn = 1;
                    }
                }
            }
            }

            footer: Column {
                width: sourceList.width
                topPadding: Math.round(12 * root.u)
                spacing: Math.round(6 * root.u)

                CLButton {
                    width: parent.width
                    height: Math.round(38 * root.u)
                    radius: Math.round(8 * root.u)
                    icon: "plus"
                    iconSize: Math.round(16 * root.u)
                    fontSize: root.fs(13)
                    text: qsTr("Agregar carpeta")
                    fillColor: "transparent"
                    onClicked: root.foldersRequested()
                }
                CLButton {
                    width: parent.width
                    height: Math.round(38 * root.u)
                    radius: Math.round(8 * root.u)
                    fontSize: root.fs(13)
                    text: qsTr("Más opciones…")
                    fillColor: "transparent"
                    onClicked: moreMenu.popup()
                }
            }
        }
        // [AI-generated text, Claude (Anthropic) — start]
        // Cutlab 1.33.8: what the other tabs keep on the left. The lists and
        // the sessions open on the right, as before; the queue has its
        // count and its buttons here
        // [AI-generated text, Claude (Anthropic) — end]
        // [AI-generated text, Claude (Anthropic) — start]
        // Cutlab 1.33.12: LISTAS and HISTORIAL list their lists / sessions
        // here, like the prototype (heads 9 bold, rows of 36 / 38 with the
        // icon, the one open on #262842); COLA has its summary and buttons
        Flickable {
            id: leftLists

            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: sourcesPanel.bottom
            anchors.margins: root.g(6)
            visible: root.tab !== 0
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            contentHeight: leftColumn.height + 24

            Column {
                id: leftColumn

                width: leftLists.width

                // + LISTA · + CAJA
                Row {
                    visible: root.tab === 1
                    width: parent.width
                    height: visible ? 36 : 0
                    spacing: 6
                    topPadding: 2

                    Repeater {
                        model: [["LISTA", "playlist"], ["CAJA", "crate"]]

                        CLButton {
                            required property var modelData

                            width: (leftColumn.width - 6) / 2
                            height: 30
                            icon: "plus"
                            iconSize: 13
                            fontSize: 10
                            fontWeight: Font.Bold
                            text: modelData[0]
                            onClicked: {
                                root.knobMenu = false;
                                root.newList(modelData[1], "");
                            }
                        }
                    }
                }
                Repeater {
                    model: root.tab === 1 || root.tab === 3 ? root.leftParents : []

                    Column {
                        id: leftSection

                        required property var modelData

                        width: leftColumn.width

                        Text {
                            leftPadding: 8
                            topPadding: 8
                            bottomPadding: 4
                            color: "#7c7f98"
                            font.family: Style.font
                            font.pixelSize: 9
                            font.weight: Font.Bold
                            font.letterSpacing: 0.8
                            text: root.labelOf(leftSection.modelData).toUpperCase()
                        }
                        Repeater {
                            model: DelegateModel {
                                id: leftChildren

                                model: root.sidebar
                                rootIndex: leftSection.modelData

                                delegate: Rectangle {
                                    id: leftRow

                                    required property int index
                                    required property var model
                                    readonly property string label: model.label !== undefined ? model.label : (model.display || "")
                                    readonly property bool picked: root.leftPicked === label && root.page && root.page.showTracks

                                    width: leftColumn.width
                                    height: root.tab === 3 ? 38 : 36
                                    radius: 7
                                    color: picked ? "#262842" : "transparent"

                                    Image {
                                        x: 8
                                        anchors.verticalCenter: parent.verticalCenter
                                        width: 15
                                        height: 15
                                        opacity: 0.6
                                        source: root.tab === 3 ? "icons/history.svg" : "icons/list.svg"
                                        sourceSize.width: 30
                                        sourceSize.height: 30
                                    }
                                    Text {
                                        x: 31
                                        width: parent.width - 39
                                        anchors.verticalCenter: parent.verticalCenter
                                        color: leftRow.picked ? "#ffffff" : "#c9cbe0"
                                        elide: Text.ElideRight
                                        wrapMode: Text.Wrap
                                        maximumLineCount: 2
                                        lineHeight: 1.15
                                        font.family: Style.font
                                        font.pixelSize: 12
                                        font.weight: Font.Medium
                                        text: leftRow.label
                                    }
                                    MouseArea {
                                        anchors.fill: parent
                                        onClicked: {
                                            root.leftPicked = leftRow.label;
                                            // Back to the base page, then the list
                                            if (root.pages.length > 1) {
                                                root.pages = root.pages.slice(0, 1);
                                            }
                                            root.openNode(leftChildren.modelIndex(leftRow.index));
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                // COLA: the head, N temas big, the length, the three buttons
                Column {
                    visible: root.tab === 2
                    width: parent.width
                    spacing: 0

                    Text {
                        leftPadding: 8
                        topPadding: 8
                        bottomPadding: 4
                        color: "#7c7f98"
                        font.family: Style.font
                        font.pixelSize: 9
                        font.weight: Font.Bold
                        font.letterSpacing: 0.8
                        text: qsTr("COLA")
                    }
                    Text {
                        leftPadding: 8
                        color: "#ffffff"
                        font.family: Style.font
                        font.pixelSize: 22
                        font.weight: Font.ExtraBold
                        text: queueCount.count === 1 ? qsTr("1 tema") : qsTr("%1 temas").arg(queueCount.count)
                    }
                    Text {
                        width: parent.width
                        leftPadding: 8
                        topPadding: 3
                        bottomPadding: 10
                        wrapMode: Text.Wrap
                        color: "#8b8da6"
                        font.family: Style.font
                        font.pixelSize: 11
                        font.weight: Font.Medium
                        text: (root.queueText() !== "" ? root.queueText() + " · " : "") + qsTr("sigue después de lo que suena")
                    }
                    Column {
                        x: 2
                        width: parent.width - 4
                        spacing: 7

                        CLButton {
                            width: parent.width
                            height: 44
                            icon: "autodj"
                            iconSize: 15
                            fontSize: 12
                            fontWeight: Font.Bold
                            text: qsTr("AUTO DJ")
                            // 1.33.13: lit while it plays (prototype)
                            lit: autoDjOn.value > 0
                            onClicked: root.autoDJRequested()
                        }
                        CLButton {
                            width: parent.width
                            height: 44
                            icon: "queue"
                            iconSize: 15
                            fontSize: 12
                            fontWeight: Font.Bold
                            text: qsTr("LLENAR CON LO QUE PEGA")
                            onClicked: root.fillQueue()
                        }
                        CLButton {
                            width: parent.width
                            height: 44
                            fontSize: 12
                            fontWeight: Font.Bold
                            textColor: Style.danger
                            borderColor: Qt.rgba(0.878, 0.282, 0.361, 0.33)
                            text: qsTr("VACIAR LA COLA")
                            enabled: queueCount.count > 0
                            opacity: enabled ? 1 : 0.4
                            onClicked: {
                                Mixxx.Cutlab.clearQueue();
                                queueCount.count = Mixxx.Cutlab.queueCount();
                                root.queueSeconds = Mixxx.Cutlab.queueSeconds();
                                root.refreshQuery();
                            }
                        }
                    }
                }
            }
        }
        // Fade at the foot of the column (#0e0f1a)
        Rectangle {
            visible: leftLists.visible
            anchors.left: leftLists.left
            anchors.right: leftLists.right
            anchors.bottom: leftLists.bottom
            height: 22
            gradient: Gradient {
                GradientStop {
                    position: 0
                    color: "#000e0f1a"
                }
                GradientStop {
                    position: 1
                    color: "#0e0f1a"
                }
            }
        }
        // [AI-generated text, Claude (Anthropic) — end]

        // Cutlab 1.33.8: the four tabs, on the row of the lower pads
        Row {
            id: tabBar

            anchors.bottom: parent.bottom
            anchors.left: parent.left
            anchors.right: parent.right
            height: root.g(44)
            spacing: root.g(7)

            Repeater {
                model: [[qsTr("CARPETAS"), "folder"], [qsTr("LISTAS"), "list"], [qsTr("COLA"), "queue"], [qsTr("HISTORIAL"), "history"]]

                // [AI-generated text, Claude (Anthropic) — start]
                // 1.33.12: the tabs of the prototype: icon 15 over the name
                // 8 heavy; the open one tinted #8f84f5 (fill 20 %, border
                // and text)
                Rectangle {
                    id: tabButton

                    required property var modelData
                    required property int index
                    readonly property bool on: root.tab === index

                    width: (tabBar.width - 3 * tabBar.spacing) / 4
                    height: tabBar.height
                    radius: root.g(9)
                    scale: tabTouch.pressed ? 0.96 : 1
                    color: on ? Qt.rgba(0.561, 0.518, 0.961, 0.2) : Style.button
                    border.width: 1
                    border.color: on ? "#8f84f5" : Style.buttonBorder

                    Column {
                        anchors.centerIn: parent
                        spacing: 3

                        Image {
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: 15
                            height: 15
                            source: tabButton.on ? `icons/${tabButton.modelData[1]}_lit.svg` : `icons/${tabButton.modelData[1]}.svg`
                            sourceSize.width: 30
                            sourceSize.height: 30
                        }
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            color: tabButton.on ? "#8f84f5" : Style.text
                            font.family: Style.font
                            font.pixelSize: 8
                            font.weight: Font.ExtraBold
                            text: tabButton.index === 2 && queueCount.count > 0 ? tabButton.modelData[0] + " " + queueCount.count : tabButton.modelData[0]
                        }
                    }
                    MouseArea {
                        id: tabTouch

                        anchors.fill: parent
                        onClicked: root.pickTab(tabButton.index)
                    }
                }
                // [AI-generated text, Claude (Anthropic) — end]
            }
        }
    }

    // ===== Right: search, compatibles, order, suggestions, tracks =====
    Item {
        id: mainPane

        anchors.top: topBar.bottom
        anchors.topMargin: root.grid ? root.g(7) : 0
        anchors.bottom: root.wide ? (root.grid ? parent.bottom : hints.top) : loadBar.top
        // Cutlab 1.33.8: typing, the results stay above the keyboard
        anchors.bottomMargin: root.typing ? root.keyboardOverlap : (root.grid ? root.g(7) : 0)
        anchors.left: sourcesPane.right
        anchors.leftMargin: root.grid ? root.g(7) : 0
        anchors.right: parent.right
        anchors.rightMargin: root.grid ? root.g(30) : 0
        visible: root.source === 0

        // Upright: the sections as chips
        Flickable {
            id: chipRow

            width: parent.width
            height: root.wide ? 0 : 44
            visible: !root.wide
            contentWidth: chipsRow.width + 24
            flickableDirection: Flickable.HorizontalFlick
            clip: true

            Row {
                id: chipsRow

                x: 12
                spacing: 6

                Repeater {
                    model: [qsTr("Carpetas"), qsTr("Géneros"), qsTr("Listas"), qsTr("Cola"), qsTr("Recientes")].concat(root.volumes.map(volume => volume.name))

                    Rectangle {
                        required property string modelData
                        required property int index
                        readonly property bool on: root.section === index

                        width: chipLabel.implicitWidth + 24
                        height: 34
                        radius: Style.radiusPanel
                        color: on ? Style.neutralDark : "transparent"
                        border.width: 1
                        border.color: on ? Style.neutral : Qt.rgba(1, 1, 1, 0.14)

                        Text {
                            id: chipLabel

                            anchors.centerIn: parent
                            color: parent.on ? Style.white : Style.text
                            font.family: Style.font
                            font.weight: Style.weightStrong
                            font.pixelSize: Style.textBody
                            text: parent.modelData
                        }
                        MouseArea {
                            anchors.fill: parent
                            onClicked: root.showSection(parent.index)
                        }
                    }
                }
            }
        }

        // Search, compatibles and the order
        Item {
            id: searchRow

            anchors.top: chipRow.bottom
            width: parent.width
            height: root.grid ? root.g(40) : (root.wide ? Math.round(54 * root.dp) : 44)

            Rectangle {
                id: searchBox

                visible: root.wide || root.searchOpen
                x: root.grid ? 0 : Math.round(14 * root.u)
                anchors.verticalCenter: parent.verticalCenter
                width: root.grid ? parent.width - root.g(76 + 92 + 66 + 3 * 7) : (root.wide ? parent.width - x - targetPicker.width - compatButton.width - orderButton.width - Math.round(40 * root.u) : parent.width - 24)
                height: root.grid ? parent.height : Math.round(40 * root.u)
                radius: root.grid ? root.g(9) : Math.round(10 * root.u)
                color: Style.raised
                border.width: root.grid ? 1 : 0
                border.color: Style.buttonBorder

                Image {
                    id: searchIcon

                    x: root.grid ? 12 : Math.round(12 * root.u)
                    anchors.verticalCenter: parent.verticalCenter
                    width: root.grid ? 15 : Math.round(16 * root.u)
                    height: width
                    source: "icons/search.svg"
                    sourceSize.width: 32
                    sourceSize.height: 32
                    opacity: 0.6
                }
                TextField {
                    id: searchField

                    // Only with the library on screen and only by a tap:
                    // hidden, it must never take the focus (that opened
                    // the keyboard over the decks)
                    enabled: root.visible
                    focusPolicy: Qt.ClickFocus
                    onActiveFocusChanged: {
                        if (activeFocus && !root.visible) {
                            focus = false;
                            Qt.inputMethod.hide();
                        }
                    }

                    anchors.left: searchIcon.right
                    anchors.leftMargin: root.grid ? 9 : Math.round(8 * root.u)
                    anchors.right: scopeChip.visible ? scopeChip.left : (clearSearch.visible ? clearSearch.left : parent.right)
                    anchors.rightMargin: Math.round(8 * root.u)
                    anchors.verticalCenter: parent.verticalCenter
                    color: Style.text
                    font.family: Style.font
                    font.pixelSize: root.grid ? 12.5 : root.fs(14)
                    placeholderText: root.searchAll ? qsTr("Buscar en toda tu música") : qsTr("Buscar en %1").arg(root.page ? root.page.title : qsTr("tu música"))
                    placeholderTextColor: root.grid ? "#7c7f98" : Style.textSecondary
                    inputMethodHints: Qt.ImhNoPredictiveText
                    background: Item {
                    }
                    onTextChanged: searchTimer.restart()

                    Timer {
                        id: searchTimer

                        interval: 300
                        onTriggered: root.applySearch()
                    }
                }
                // 1.32.8: where the search looks; a tap switches
                CLButton {
                    id: scopeChip

                    anchors.right: clearSearch.left
                    anchors.verticalCenter: parent.verticalCenter
                    visible: searchField.text !== ""
                    width: scopeMetrics.advanceWidth + Math.round(20 * root.u)
                    height: Math.round(26 * root.u)
                    radius: height / 2
                    bordered: true
                    fillColor: root.searchAll ? Style.neutralDark : "transparent"
                    onClicked: root.setSearchAll(!root.searchAll)

                    TextMetrics {
                        id: scopeMetrics

                        font: scopeText.font
                        text: scopeText.text
                    }
                    Text {
                        id: scopeText

                        anchors.centerIn: parent
                        color: Style.text
                        font.family: Style.font
                        font.weight: Style.weightStrong
                        font.pixelSize: root.fs(11)
                        text: root.searchAll ? qsTr("Toda tu música") : qsTr("Esta carpeta")
                    }
                }
                // Clears what was typed
                CLButton {
                    id: clearSearch

                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.height
                    height: parent.height
                    visible: searchField.text !== ""
                    icon: "close"
                    iconSize: Math.round(14 * root.u)
                    bordered: false
                    fillColor: "transparent"
                    onClicked: {
                        searchField.text = "";
                        root.applySearch();
                    }
                }
            }
            // [AI-generated text, Claude (Anthropic) — start]
            // Cutlab 1.33.8: CARGAR EN A | B, the deck a track goes to
            // (the frame of that deck above, LOAD on the controller, the
            // buttons of a picked row). The list then compares with the
            // other deck.
            // [AI-generated text, Claude (Anthropic) — end]
            Item {
                id: targetPicker

                visible: root.wide && !root.grid
                anchors.verticalCenter: parent.verticalCenter
                anchors.right: compatButton.left
                anchors.rightMargin: Math.round(8 * root.u)
                width: visible ? Math.round(104 * root.dp) : 0
                height: Math.round(40 * root.dp)

                Text {
                    id: targetCaption

                    anchors.top: parent.top
                    color: Style.textSecondary
                    font.family: Style.font
                    font.weight: Style.weightBold
                    font.pixelSize: Math.max(8, Math.round(8 * root.dp))
                    font.letterSpacing: 0.6
                    text: qsTr("CARGAR EN")
                }
                Row {
                    anchors.bottom: parent.bottom
                    width: parent.width
                    height: parent.height - targetCaption.height - 2
                    spacing: 3

                    Repeater {
                        model: ["[Channel1]", "[Channel2]"]

                        Rectangle {
                            required property string modelData
                            readonly property bool on: root.defaultGroup() === modelData

                            width: (targetPicker.width - 3) / 2
                            height: parent.height
                            radius: Math.round(6 * root.dp)
                            color: on ? Style.deckColor(modelData) : Style.raised
                            border.width: on ? 0 : 1
                            border.color: Qt.rgba(1, 1, 1, 0.14)

                            Text {
                                anchors.centerIn: parent
                                color: parent.on ? Style.background : Style.text
                                font.family: Style.font
                                font.weight: Style.weightBold
                                font.pixelSize: root.fs(15)
                                text: Style.deckLetter(parent.modelData)
                            }
                            MouseArea {
                                anchors.fill: parent
                                onClicked: {
                                    root.targetGroup = parent.modelData;
                                    root.refreshSuggestions();
                                    if (root.compatible) {
                                        root.freezeCompatible();
                                        root.applySearch();
                                    }
                                }
                            }
                        }
                    }
                }
            }
            CLButton {
                id: compatButton

                anchors.verticalCenter: parent.verticalCenter
                anchors.right: root.wide ? orderButton.left : undefined
                anchors.rightMargin: Math.round(8 * root.u)
                visible: !root.grid && (root.wide || !root.searchOpen)
                x: 12
                // Narrow, up to the order button
                // 1.32.8: from the measured text, not from the label (whose
                // width depends on this one: a binding loop)
                width: root.wide ? compatMetrics.advanceWidth + Math.round(28 * root.u)
                    : Math.max(Math.round(90 * root.u), Math.min(compatMetrics.advanceWidth + Math.round(28 * root.u), orderButton.x - x - 8))
                height: Math.round((root.wide ? 40 : 32) * root.u)
                radius: height / 2
                fillColor: root.compatible ? Style.neutralDark : "transparent"
                bordered: true

                TextMetrics {
                    id: compatMetrics

                    font: compatText.font
                    text: compatText.text
                }
                Text {
                    id: compatText

                    anchors.centerIn: parent
                    color: root.compatible ? Style.white : (root.wide ? Style.text : Style.neutral)
                    font.family: Style.font
                    font.weight: Style.weightStrong
                    font.pixelSize: root.fs(root.wide ? 13 : 12)
                    // Narrow it never runs under the order: it cuts the end
                    width: Math.min(compatMetrics.advanceWidth + 1, parent.width - Math.round(20 * root.u))
                    elide: Text.ElideRight
                    horizontalAlignment: Text.AlignHCenter
                    text: {
                        const group = root.compatible ? root.compatGroup : root.versusGroup;
                        const bpm = root.compatible ? root.compatBpm : (group === "[Channel2]" ? bpm2.value : bpm1.value);
                        const key = root.compatible ? root.compatKey : Mixxx.Cutlab.deckKey(group);
                        const base = root.wide ? qsTr("Compat. con %1").arg(Style.deckLetter(group)) : qsTr("Compatibles con %1").arg(Style.deckLetter(group));
                        return root.wide || bpm <= 0 ? base : base + " · " + Math.round(bpm) + " BPM" + (key !== "" ? " · " + key : "");
                    }
                }
                onClicked: {
                    if (!root.compatible) {
                        root.freezeCompatible();
                    }
                    root.compatible = !root.compatible;
                    root.applySearch();
                }
            }
            CLButton {
                id: orderButton

                anchors.verticalCenter: parent.verticalCenter
                anchors.right: root.wide ? parent.right : searchToggle.left
                anchors.rightMargin: root.wide ? Math.round(14 * root.u) : 4
                visible: !root.grid && (root.wide || !root.searchOpen)
                width: orderText.implicitWidth + Math.round(28 * root.u)
                height: compatButton.height
                radius: height / 2
                fillColor: "transparent"
                bordered: root.wide

                Text {
                    id: orderText

                    anchors.centerIn: parent
                    color: root.wide ? Style.text : Style.textSecondary
                    font.family: Style.font
                    font.weight: root.wide ? Style.weightStrong : Style.weightMedium
                    font.pixelSize: root.fs(root.wide ? 13 : 12)
                    text: qsTr("Orden: %1").arg(root.sortNames[root.sortId]) + (root.sortAscending ? " ↑" : " ↓")
                }
                onClicked: sortMenu.popup(orderButton, 0, orderButton.height + 4)
            }
            // [AI-generated text, Claude (Anthropic) — start]
            // Cutlab 1.33.12 (grid): the row of the prototype after the
            // search: CARGAR EN A | B (84), COMPAT. (76), ORDEN (92) and the
            // tracks without analysis (66), 7 apart
            Row {
                visible: root.grid
                anchors.right: parent.right
                height: parent.height
                spacing: root.g(7)

                // 1.33.26 (Lui): gone; the row of a track already says
                // CARGAR EN A / B (AI-generated, Claude)
                Rectangle {
                    visible: false
                    width: root.g(96)
                    height: parent.height
                    radius: root.g(9)
                    color: Style.button
                    border.width: 1
                    border.color: Style.buttonBorder

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: 5
                        color: "#8b8da6"
                        font.family: Style.font
                        font.pixelSize: 8
                        font.weight: Font.Bold
                        font.letterSpacing: 0.45
                        text: qsTr("CARGAR EN")
                    }
                    Row {
                        x: 6
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: 5
                        width: parent.width - 12
                        height: Math.min(20, parent.height - 22)
                        spacing: 5

                        Repeater {
                            model: ["[Channel1]", "[Channel2]"]

                            Rectangle {
                                required property string modelData
                                readonly property bool on: root.defaultGroup() === modelData

                                width: (parent.width - 4) / 2
                                height: parent.height
                                radius: 5
                                color: on ? (modelData === "[Channel1]" ? "#8f84f5" : "#45bfd4") : "#22243a"

                                Text {
                                    anchors.centerIn: parent
                                    color: parent.on ? "#14152a" : "#8b8da6"
                                    font.family: Style.font
                                    font.pixelSize: 11
                                    font.weight: Font.ExtraBold
                                    text: Style.deckLetter(parent.modelData)
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    onClicked: {
                                        root.targetGroup = parent.modelData;
                                        root.refreshSuggestions();
                                        if (root.compatible) {
                                            root.freezeCompatible();
                                            root.applySearch();
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
                CLButton {
                    width: root.g(76)
                    height: parent.height
                    radius: root.g(9)
                    fontSize: 11
                    fontWeight: Font.Bold
                    text: qsTr("COMPAT.")
                    highlighted: root.compatible
                    lit: root.compatible
                    litColor: "#ffffff"
                    fillColor: root.compatible ? Style.neutral : Style.button
                    textColor: root.compatible ? "#14152a" : Style.text
                    onClicked: {
                        if (!root.compatible) {
                            root.freezeCompatible();
                        }
                        root.compatible = !root.compatible;
                        root.applySearch();
                    }
                }
                CLButton {
                    id: gridOrder

                    width: root.g(92)
                    height: parent.height
                    radius: root.g(9)
                    onClicked: sortMenu.popup(gridOrder, 0, gridOrder.height + 4)

                    Column {
                        anchors.centerIn: parent

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            color: "#8b8da6"
                            font.family: Style.font
                            font.pixelSize: 8
                            font.weight: Font.Bold
                            text: qsTr("ORDEN")
                        }
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            color: Style.text
                            font.family: Style.font
                            font.pixelSize: 11
                            font.weight: Font.Bold
                            text: root.sortNames[root.sortId].toUpperCase() + (root.sortAscending ? " ↑" : " ↓")
                        }
                    }
                }
                CLButton {
                    width: root.g(66)
                    height: parent.height
                    radius: root.g(9)
                    onClicked: {
                        Mixxx.Cutlab.analyzeMissing();
                        root.missing = Mixxx.Cutlab.missingAnalysis();
                    }

                    Column {
                        anchors.centerIn: parent

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            color: root.missing + root.failedAnalysis > 0 ? "#f0a030" : Style.ok
                            font.family: Style.font
                            font.pixelSize: 12
                            font.weight: Font.ExtraBold
                            text: root.missing + root.failedAnalysis > 0 ? String(root.missing + root.failedAnalysis) : "✓"
                        }
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            color: "#8b8da6"
                            font.family: Style.font
                            font.pixelSize: 7
                            font.weight: Font.Bold
                            text: root.missing + root.failedAnalysis > 0 ? qsTr("SIN ANALIZAR") : qsTr("ANALIZADO")
                        }
                    }
                }
            }
            // [AI-generated text, Claude (Anthropic) — end]
            CLButton {
                id: searchToggle

                visible: !root.wide
                anchors.right: parent.right
                anchors.rightMargin: Style.spaceMd
                anchors.verticalCenter: parent.verticalCenter
                width: 36
                height: 36
                radius: Style.radiusControl
                icon: root.searchOpen ? "close" : "search"
                iconSize: 16
                fillColor: "transparent"
                onClicked: {
                    root.searchOpen = !root.searchOpen;
                    if (root.searchOpen) {
                        searchField.forceActiveFocus();
                    } else if (searchField.text !== "") {
                        searchField.text = "";
                    }
                }
            }
            Rectangle {
                anchors.bottom: parent.bottom
                width: parent.width
                height: 1
                color: Qt.rgba(1, 1, 1, 0.07)
                visible: root.wide && !root.grid
            }
        }

        // The tracks that suit the one playing, Tidal style
        Item {
            id: suggestionStrip

            anchors.top: searchRow.bottom
            width: parent.width
            readonly property bool queueRow: root.grid && !root.typing && root.page && root.page.queue === true
            height: queueRow ? root.g(7 + 44) : !root.typing && root.suggestions.length > 0 && root.page && root.page.showTracks && !root.page.queue && !(root.grid && root.section === 4) && (root.wide || root.focusSuggestions)
                ? (root.grid ? root.g(7 + 44) : suggestionHeader.height + Math.round(52 * root.u) + Math.round(26 * root.u)) : 0
            visible: height > 0
            clip: true

            // [AI-generated text, Claude (Anthropic) — start]
            // Cutlab 1.33.13 (grid, COLA): instead of the suggestions, the
            // track that comes next (prototype "SIGUE")
            Rectangle {
                id: nextRow

                readonly property var next: suggestionStrip.queueRow && trackView.count > 0 && root.tracklist ? root.tracklist.getTrack(0) : null

                visible: suggestionStrip.queueRow
                y: root.g(7)
                width: parent.width
                height: root.g(44)
                radius: root.g(9)
                color: "#0e0f1a"
                border.width: 1
                border.color: "#262842"

                Row {
                    x: 12
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 10

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        color: "#ffffff"
                        font.family: Style.font
                        font.pixelSize: 12
                        font.weight: Font.ExtraBold
                        text: qsTr("SIGUE")
                    }
                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 26
                        height: 26
                        radius: 4
                        color: "#22243a"
                        clip: true

                        Image {
                            anchors.fill: parent
                            fillMode: Image.PreserveAspectCrop
                            source: nextRow.next ? nextRow.next.coverArtUrl : ""
                            visible: status === Image.Ready
                        }
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        width: Math.max(0, nextRow.width - 12 - 10 - 26 - 10 - 40 - nextWhere.implicitWidth - 24 - 12)
                        elide: Text.ElideRight
                        color: "#c9cbe0"
                        font.family: Style.font
                        font.pixelSize: 12
                        textFormat: Text.StyledText
                        text: nextRow.next ? "<b><font color=\"#ffffff\">" + nextRow.next.title + "</font></b> · " + nextRow.next.artist : qsTr("La cola está vacía")
                    }
                }
                Text {
                    id: nextWhere

                    anchors.right: parent.right
                    anchors.rightMargin: 12
                    anchors.verticalCenter: parent.verticalCenter
                    color: "#8b8da6"
                    font.family: Style.font
                    font.pixelSize: 12
                    text: qsTr("entra en %1 cuando termine %2").arg(Style.deckLetter(root.defaultGroup())).arg(Style.deckLetter(root.versusGroup)) + (autoDjOn.value > 0 ? " · AUTO DJ" : "")
                }
            }
            // Cutlab 1.33.12 (grid): the label cell of the prototype (a pad
            // wide, tinted in the color of the deck it loads to)
            // 1.33.26 (Lui): the label cell is gone, the three cards take the
            // row (AI-generated, Claude)
            Rectangle {
                visible: false
                y: root.g(7)
                width: root.g(77)
                height: root.g(44)
                radius: root.g(9)
                readonly property color deck: Style.deckColor(root.defaultGroup())
                color: Qt.rgba(deck.r, deck.g, deck.b, 0.13)
                border.width: 1
                border.color: Qt.rgba(deck.r, deck.g, deck.b, 0.4)

                // 1.33.25: fixed line boxes (11 + 13 + 11), centered with
                // room around them (AI-generated, Claude)
                Column {
                    x: 9
                    width: parent.width - 18
                    anchors.verticalCenter: parent.verticalCenter

                    Text {
                        width: parent.width
                        height: 11
                        verticalAlignment: Text.AlignVCenter
                        elide: Text.ElideRight
                        color: "#8b8da6"
                        font.family: Style.font
                        font.pixelSize: 8
                        font.weight: Font.Bold
                        font.letterSpacing: 0.4
                        text: qsTr("SUGERIDOS")
                    }
                    Text {
                        height: 13
                        verticalAlignment: Text.AlignVCenter
                        color: root.defaultGroup() === "[Channel1]" ? "#8f84f5" : "#45bfd4"
                        font.family: Style.font
                        font.pixelSize: 11
                        font.weight: Font.ExtraBold
                        text: qsTr("PARA %1").arg(Style.deckLetter(root.defaultGroup()))
                    }
                    Text {
                        width: parent.width
                        height: 11
                        verticalAlignment: Text.AlignVCenter
                        elide: Text.ElideRight
                        color: "#8b8da6"
                        font.family: Style.font
                        font.pixelSize: 8
                        font.weight: Font.DemiBold
                        text: qsTr("pegan con %1").arg(Style.deckLetter(root.versusGroup))
                    }
                }
            }
            // [AI-generated text, Claude (Anthropic) — end]
            Row {
                id: suggestionHeader

                visible: !root.grid
                x: Math.round(14 * root.u)
                y: Math.round(10 * root.u)
                spacing: Math.round(8 * root.u)
                height: Math.round(18 * root.u)

                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: sugLetter.implicitWidth + 12
                    height: sugLetter.implicitHeight + 2
                    radius: 4
                    color: Style.deckColor(root.versusGroup)

                    Text {
                        id: sugLetter

                        anchors.centerIn: parent
                        color: Style.background
                        font.family: Style.mono
                        font.weight: Style.weightBold
                        font.pixelSize: root.fs(11)
                        text: Style.deckLetter(root.versusGroup)
                    }
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    color: root.focusSuggestions ? Style.neutral : Style.text
                    font.family: Style.font
                    font.weight: Style.weightBold
                    font.pixelSize: root.fs(13)
                    text: root.wide ? qsTr("SUGERIDOS PARA %1").arg(Style.deckLetter(root.defaultGroup())) : qsTr("Sugeridos para lo que suena en %1").arg(Style.deckLetter(root.versusGroup))
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: root.wide
                    color: Style.textSecondary
                    font.family: Style.font
                    font.weight: Style.weightMedium
                    font.pixelSize: root.fs(12)
                    text: qsTr("pegan con lo que suena en %1").arg(Style.deckLetter(root.versusGroup))
                }
            }
            Text {
                anchors.right: parent.right
                anchors.rightMargin: Math.round(14 * root.u)
                anchors.verticalCenter: suggestionHeader.verticalCenter
                visible: false
                color: Style.textSecondary
                font.family: Style.font
                font.weight: Style.weightMedium
                font.pixelSize: root.fs(12)
                textFormat: Text.StyledText
                text: qsTr("<b><font color=\"#f4f5fb\">SHIFT + BROWSE</font></b> para recorrerlos")
            }
            ListView {
                id: suggestionView

                visible: !suggestionStrip.queueRow

                // 1.33.12 (grid): three cards after the label cell
                y: root.grid ? root.g(7) : suggestionHeader.y + suggestionHeader.height + Math.round(6 * root.u)
                x: root.grid ? 0 : Math.round(14 * root.u)
                width: root.grid ? parent.width - x : parent.width - 2 * x
                height: root.grid ? root.g(44) : Math.round(52 * root.u)
                orientation: ListView.Horizontal
                spacing: root.grid ? root.g(7) : Math.round(8 * root.u)
                clip: true
                model: root.suggestions

                delegate: Rectangle {
                    id: suggestion

                    required property var modelData
                    required property int index
                    readonly property bool picked: root.focusSuggestions && root.selectedSuggestion === index

                    width: root.grid ? (suggestionView.width - 2 * suggestionView.spacing) / 3 : (root.wide ? (suggestionView.width - 3 * suggestionView.spacing) / 4 : 220)
                    height: suggestionView.height
                    radius: root.grid ? root.g(9) : Math.round(10 * root.u)
                    color: root.grid ? (picked ? Style.buttonPressed : Style.button) : (picked ? Style.track : Style.panel)
                    border.width: picked ? 2 : 1
                    border.color: picked ? Style.neutral : (root.grid ? Style.buttonBorder : Qt.rgba(0.55, 0.52, 1, 0.25))

                    Rectangle {
                        id: sugCover

                        x: root.grid ? 8 : Math.round(8 * root.u)
                        anchors.verticalCenter: parent.verticalCenter
                        width: root.grid ? 30 : Math.round(36 * root.u)
                        height: width
                        radius: root.grid ? 4 : Math.round(6 * root.u)
                        color: Style.buttonPressed
                        clip: true

                        // 1.33.18: the album cover, as in the prototype (AI-generated, Claude)
                        Image {
                            anchors.fill: parent
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                            sourceSize.width: 64
                            sourceSize.height: 64
                            source: suggestion.modelData.coverArtUrl || ""
                            visible: status === Image.Ready
                        }
                    }
                    Column {
                        anchors.left: sugCover.right
                        anchors.leftMargin: Math.round(8 * root.u)
                        anchors.right: sugBpm.left
                        anchors.rightMargin: Math.round(6 * root.u)
                        anchors.verticalCenter: parent.verticalCenter

                        Text {
                            width: parent.width
                            elide: Text.ElideRight
                            color: Style.text
                            font.family: Style.font
                            font.weight: root.grid ? Font.Bold : Style.weightStrong
                            font.pixelSize: root.grid ? 12 : root.fs(13)
                            text: suggestion.modelData.title
                        }
                        Text {
                            width: parent.width
                            elide: Text.ElideRight
                            color: root.grid ? "#8b8da6" : Style.textSecondary
                            font.family: Style.font
                            font.pixelSize: root.grid ? 9.5 : root.fs(11)
                            text: suggestion.modelData.why || suggestion.modelData.artist
                        }
                    }
                    Text {
                        id: sugBpm

                        anchors.right: parent.right
                        anchors.rightMargin: Math.round(8 * root.u)
                        anchors.verticalCenter: parent.verticalCenter
                        color: Style.text
                        font.family: root.grid ? Style.font : Style.mono
                        font.weight: Style.weightBold
                        font.pixelSize: root.grid ? 12 : root.fs(12)
                        text: suggestion.modelData.bpm > 0 ? suggestion.modelData.bpm.toFixed(1) : ""
                    }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: root.loadUrl(suggestion.modelData.url, root.defaultGroup())
                    }
                }
            }
            Rectangle {
                anchors.bottom: parent.bottom
                width: parent.width
                height: 1
                color: Qt.rgba(1, 1, 1, 0.07)
                visible: !root.grid
            }
        }

        // The header of the table (sideways)
        Item {
            id: tableHeader

            anchors.top: suggestionStrip.bottom
            // 1.33.12 (grid): the list is a panel 7 under the suggestions
            anchors.topMargin: root.grid ? root.g(7) : 0
            width: parent.width
            height: root.wide && !root.typing && root.page && root.page.showTracks ? (root.grid ? 24 : Math.round(28 * root.u)) : 0
            visible: height > 0

            // [AI-generated text, Claude (Anthropic) — start]
            // Cutlab 1.33.12: the panel of the list (#0e0f1a, radius 9) from
            // this header to the bottom; the header 24 with its line
            Rectangle {
                visible: root.grid
                z: -1
                width: parent.width
                height: mainPane.height - tableHeader.y
                radius: root.g(9)
                color: Style.panel
            }
            Rectangle {
                visible: root.grid
                anchors.bottom: parent.bottom
                width: parent.width
                height: 1
                color: "#1d1f30"
            }
            // [AI-generated text, Claude (Anthropic) — end]
            Text {
                x: root.grid ? (root.numbered ? 22 : 0) + 10 + 30 + 10 : Math.round(14 * root.u) + Math.round(8 * root.u) + Math.round(44 * root.u) + Math.round(12 * root.u)
                width: root.grid ? parent.width - x - 236 : implicitWidth
                elide: Text.ElideRight
                anchors.verticalCenter: parent.verticalCenter
                color: root.grid ? "#7c7f98" : Style.textSecondary
                font.family: Style.font
                font.weight: root.grid ? Font.Bold : Style.weightStrong
                font.pixelSize: root.grid ? 8.5 : root.fs(11)
                font.letterSpacing: root.grid ? 0.7 : 0.5
                textFormat: root.grid ? Text.StyledText : Text.PlainText
                text: root.grid && root.page ? root.page.title.toUpperCase() + (trackView.count > 0 ? " <font color=\"#55586e\">· " + qsTr("%1 temas").arg(trackView.count) + "</font>" : "") : qsTr("TEMA")
            }
            Row {
                anchors.right: parent.right
                anchors.rightMargin: root.grid ? 10 : Math.round(16 * root.u)
                anchors.verticalCenter: parent.verticalCenter
                spacing: root.grid ? 0 : Math.round(12 * root.u)

                Repeater {
                    model: [
                        {t: qsTr("BPM"), w: 64, g: 44, right: true},
                        {t: qsTr("TON."), w: 46, g: 40, right: false},
                        {t: qsTr("DUR."), w: 56, g: 38, right: true},
                        {t: qsTr("CON %1").arg(Style.deckLetter(root.versusGroup)), w: 150, g: 104, right: false}
                    ]

                    Text {
                        required property var modelData

                        width: root.grid ? modelData.g : Math.round(modelData.w * root.u)
                        horizontalAlignment: modelData.right ? Text.AlignRight : (root.grid && modelData.g === 40 ? Text.AlignHCenter : Text.AlignLeft)
                        leftPadding: root.grid && modelData.g === 104 ? 12 : 0
                        color: root.grid ? "#7c7f98" : Style.textSecondary
                        font.family: Style.font
                        font.weight: root.grid ? Font.Bold : Style.weightStrong
                        font.pixelSize: root.grid ? 8.5 : root.fs(11)
                        font.letterSpacing: root.grid ? 0.7 : 0.5
                        text: modelData.t
                    }
                }
            }
        }

        // The analysis, always in sight while something is missing: how far
        // it goes, whether it waits for the decks, and Analizar todo
        Rectangle {
            id: analysisBar

            readonly property int done: Mixxx.Cutlab.analysisDone
            readonly property int total: Mixxx.Cutlab.analysisTotal
            readonly property bool running: total > 0
            readonly property int failed: root.failedAnalysis
            readonly property bool scanning: Mixxx.Cutlab.scanning

            anchors.top: tableHeader.bottom
            x: trackView.x
            width: trackView.width
            visible: scanning || running || (!root.grid && (root.missing > 0 || failed > 0))
            height: visible ? Math.round(40 * root.u) : 0
            radius: Math.round(8 * root.u)
            color: Style.raised
            clip: true

            // The scan has no total: a band that sweeps the bar
            Rectangle {
                id: scanSweep

                visible: analysisBar.scanning
                width: parent.width * 0.25
                height: parent.height
                radius: parent.radius
                color: Style.neutralDark

                SequentialAnimation on x {
                    running: scanSweep.visible && root.visible
                    loops: Animation.Infinite

                    NumberAnimation {
                        from: 0
                        to: analysisBar.width - scanSweep.width
                        duration: 1100
                        easing.type: Easing.InOutQuad
                    }
                    NumberAnimation {
                        from: analysisBar.width - scanSweep.width
                        to: 0
                        duration: 1100
                        easing.type: Easing.InOutQuad
                    }
                }
            }
            // Progress
            Rectangle {
                visible: analysisBar.running && !analysisBar.scanning
                width: parent.width * (analysisBar.total > 0 ? analysisBar.done / analysisBar.total : 0)
                height: parent.height
                radius: parent.radius
                color: Style.neutralDark
            }
            Text {
                anchors.left: parent.left
                anchors.leftMargin: Math.round(12 * root.u)
                anchors.right: analyzeAllButton.left
                anchors.rightMargin: Style.spaceSm
                anchors.verticalCenter: parent.verticalCenter
                color: Style.text
                elide: Text.ElideRight
                font.family: Style.font
                font.pixelSize: root.fs(13)
                text: {
                    let main;
                    if (analysisBar.scanning) {
                        main = Mixxx.Cutlab.scannedTracks > 0
                            ? qsTr("Escaneando %1 temas…").arg(Mixxx.Cutlab.scannedTracks)
                            : qsTr("Escaneando la música…");
                    } else if (analysisBar.running) {
                        main = Mixxx.Cutlab.analysisHeld
                            ? qsTr("Análisis en pausa mientras suena un deck · %1 de %2").arg(analysisBar.done).arg(analysisBar.total)
                            : qsTr("Analizando %1 de %2").arg(analysisBar.done).arg(analysisBar.total);
                    } else if (root.missing > 0) {
                        main = qsTr("%1 temas sin BPM ni tonalidad").arg(root.missing);
                    } else {
                        main = qsTr("Todo analizado");
                    }
                    return analysisBar.failed > 0 ? main + " · " + qsTr("%1 no se pudieron analizar").arg(analysisBar.failed) : main;
                }
            }
            CLButton {
                id: analyzeAllButton

                anchors.right: parent.right
                anchors.rightMargin: Math.round(4 * root.u)
                anchors.verticalCenter: parent.verticalCenter
                visible: !analysisBar.running && !analysisBar.scanning && root.missing > 0
                width: visible ? Math.round(120 * root.u) : 0
                height: parent.height - Math.round(8 * root.u)
                text: qsTr("Analizar todo")
                fontSize: root.fs(13)
                highlighted: true
                onClicked: {
                    Mixxx.Cutlab.analyzeMissing();
                    root.missing = Mixxx.Cutlab.missingAnalysis();
                }
            }
        }
        Connections {
            target: Mixxx.Cutlab

            function onAnalysisChanged() {
                if (Mixxx.Cutlab.analysisTotal <= 0) {
                    root.missing = Mixxx.Cutlab.missingAnalysis();
                    root.failedAnalysis = Mixxx.Cutlab.analysisFailed;
                }
            }
        }

        ListView {
            id: trackView

            anchors.top: analysisBar.bottom
            anchors.topMargin: analysisBar.visible ? 4 : 0
            anchors.bottom: parent.bottom
            x: root.grid ? 0 : (root.wide ? Math.round(8 * root.u) : 8)
            width: parent.width - 2 * x
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            spacing: root.grid ? 0 : 2
            model: root.page && root.page.showTracks ? root.tracklist : null
            onModelChanged: root.selectedRow = -1
            // 1.30: the rows that leave the screen are reused for the ones
            // that come in, instead of built again on every scroll step
            reuseItems: true
            cacheBuffer: Math.round(240 * root.u)
            ScrollBar.vertical: ScrollBar {
            }

            // Lists of playlists, crates, sessions or genres come first
            header: Column {
                width: trackView.width

                // Above the playlists and crates: make new ones
                Row {
                    x: 8
                    height: root.page && !root.wide && root.section === 2 && !root.page.showTracks ? 52 : 0
                    visible: height > 0
                    spacing: 8

                    CLButton {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 150
                        height: 40
                        icon: "plus"
                        text: qsTr("Nueva lista")
                        iconSize: 16
                        fontSize: 14
                        onClicked: {
                            root.knobMenu = false;
                            root.newList("playlist", "");
                        }
                    }
                    CLButton {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 150
                        height: 40
                        icon: "plus"
                        text: qsTr("Nueva caja")
                        iconSize: 16
                        fontSize: 14
                        onClicked: {
                            root.knobMenu = false;
                            root.newList("crate", "");
                        }
                    }
                }

                Repeater {
                    model: root.page && root.page.genres ? root.genreRows : []

                    NodeRow {
                        required property var modelData

                        width: trackView.width
                        text: (modelData.name === "" ? qsTr("Sin género") : modelData.name) + "  ·  " + modelData.count
                        icon: "list"
                        onClicked: root.pickSource(root.genreSource(modelData))
                    }
                }
                // Cutlab 1.32.0: the folders inside the folder on screen
                // (and the folders of the library upright), with A / B on
                // the one a deck's track comes from
                Repeater {
                    model: root.page && root.page.subfolders ? root.page.subfolders : []

                    NodeRow {
                        required property var modelData
                        readonly property var decks: root.decksFrom(modelData.path)

                        width: trackView.width
                        text: (decks.length > 0 ? "[" + decks.map(group => Style.deckLetter(group)).join(" ") + "]  " : "")
                            + modelData.name + "  ·  " + modelData.count
                        icon: "folder"
                        onClicked: root.push({title: modelData.name, parents: [], node: root.featureIndex("tracks"), showTracks: true,
                                              filter: "location:\"" + modelData.path + "/\"",
                                              subfolders: Mixxx.Cutlab.subFolders(modelData.path)})
                    }
                }
                // Cutlab 1.32.0: the subgenres of the genre on screen
                Repeater {
                    model: root.page && root.page.subgenres ? root.page.subgenres : []

                    NodeRow {
                        required property var modelData

                        width: trackView.width
                        text: modelData.name + "  ·  " + modelData.count
                        icon: "folder"
                        onClicked: root.push({title: root.page.title + " · " + modelData.name, parents: [], node: root.featureIndex("tracks"), showTracks: true, filter: modelData.filter})
                    }
                }
                Repeater {
                    // 1.33.12: in the grid they are on the left
                    model: root.page && !root.wide ? root.page.parents : []

                    Column {
                        id: parentSection

                        required property var modelData
                        required property int index

                        width: trackView.width

                        Text {
                            leftPadding: Style.spaceLg
                            topPadding: Style.spaceLg
                            bottomPadding: Style.spaceSm
                            color: Style.textSecondary
                            font.family: Style.font
                            font.pixelSize: root.fs(11)
                            font.weight: Style.weightStrong
                            font.letterSpacing: 0.6
                            text: root.labelOf(parentSection.modelData).toUpperCase()
                            visible: root.page && root.page.parents.length > 1
                        }
                        Repeater {
                            model: DelegateModel {
                                id: childNodes

                                model: root.sidebar
                                rootIndex: parentSection.modelData

                                delegate: NodeRow {
                                    required property int index
                                    required property var model

                                    width: trackView.width
                                    text: model.label !== undefined ? model.label : (model.display || "")
                                    icon: root.section === 4 ? "history" : "list"
                                    onClicked: root.openNode(childNodes.modelIndex(index))
                                }
                            }
                        }
                    }
                }
                // Above the Auto DJ queue
                Row {
                    x: 8
                    height: root.page && root.page.queue && !root.wide ? 48 : 0
                    visible: height > 0
                    spacing: 8

                    CLButton {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 150
                        height: 40
                        icon: "autodj"
                        text: qsTr("Auto DJ")
                        iconSize: 18
                        fontSize: 14
                        onClicked: root.autoDJRequested()
                    }
                    CLButton {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 190
                        height: 40
                        icon: "queue"
                        text: qsTr("Llenar la cola")
                        iconSize: 18
                        fontSize: 14
                        highlighted: true
                        textColor: Style.white
                        onClicked: root.fillQueue()
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        color: Style.textSecondary
                        font.family: Style.font
                        font.pixelSize: Style.textSmall
                        text: qsTr("con temas que pegan con %1").arg(Style.deckLetter(root.versusGroup))
                    }
                }
            }

            delegate: LibTrackRow {
                required property int index

                width: trackView.width
                row: index
                trackModel: trackView.model
                compact: !root.wide
                u: root.wide ? root.u : 1
                grid: root.grid
                numbered: root.numbered
                pickColor: Style.deckColor(root.defaultGroup())
                selected: root.selectedRow === index && root.focusColumn !== 2
                versusBpm: root.versusGroup === "[Channel2]" ? bpm2.value : bpm1.value
                versusKey: root.versusKey
                loadedUrlA: root.loadedUrlA
                loadedUrlB: root.loadedUrlB
                // A tap on the row only picks it (scroll and tap without
                // fear); the cover loads it on the free deck, or dragged to
                // the side of A or B on that deck
                onClicked: {
                    // Cutlab 1.33.8: a second tap closes its buttons
                    root.selectedRow = root.wide && root.selectedRow === index ? -1 : index;
                    root.focusColumn = 1;
                }
                onQueueRequested: root.addToQueue(root.urlAt(index), false)
                onListRequested: {
                    trackMenu.url = root.urlAt(index);
                    root.openAddMenu();
                }
                onStemsRequested: stemsPopup.openFor(root.urlAt(index))
                onFolderRequested: root.openFolderOf(root.urlAt(index))
                onCoverTapped: root.load(index, root.freeGroup())
                onCoverDropped: group => root.load(index, group)
                onLoadRequested: group => root.load(index, group !== "" ? group : root.defaultGroup())
                onMenuRequested: {
                    root.selectedRow = index;
                    root.focusColumn = 1;
                    trackMenu.track = trackView.model ? trackView.model.getTrack(index) : null;
                    root.openTrackMenu(index, false);
                }
            }

            Text {
                anchors.centerIn: parent
                width: parent.width - 48
                horizontalAlignment: Text.AlignHCenter
                color: Style.textSecondary
                font.family: Style.font
                font.pixelSize: Style.textBody
                wrapMode: Text.WordWrap
                visible: root.page && root.page.showTracks && trackView.count === 0
                text: searchField.text !== "" || root.compatible ? qsTr("Nada coincide. Probá sin «Compatibles» o con otra búsqueda.")
                    : (root.page && root.page.queue ? qsTr("La cola está vacía. Apretá «Llenar la cola», mantené un tema → Agregar a la cola, o con la controladora SHIFT + BROWSE.") : qsTr("No hay temas acá"))
            }
        }
    }

    property bool searchOpen: false
    // 1.32.8: the search looks in the whole library and by likeness (typos,
    // accents, any order); "Esta carpeta" keeps it to the folder or list on
    // screen, the exact way
    property bool searchAll: Mixxx.Application.configValue("[Cutlab]", "search_all", "1") === "1"
    function setSearchAll(on) {
        root.searchAll = on;
        Mixxx.Application.setConfigValue("[Cutlab]", "search_all", on ? "1" : "0");
        root.applySearch();
    }
    readonly property bool searchingAll: root.searchAll && searchField.text.trim() !== ""

    // 1.32.8: built only while streaming is shown (before, it was always
    // there, hidden, fetching covers from the internet)
    Loader {
        anchors.top: topBar.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: hints.top
        active: root.source === 1
        visible: active
        sourceComponent: StreamingComponent.StreamingHub {
            targetDeck: root.targetGroup.startsWith("[Channel") ? root.targetGroup : "[Channel1]"
        }
    }

    // ===== Bottom: the controller (sideways) or LOAD A / B (upright) =====
    HintsBar {
        id: hints

        anchors.bottom: parent.bottom
        width: parent.width
        // 1.33.12: not in the grid of the prototype
        height: 0
        visible: height > 0
        u: root.u
        hints: [
            [qsTr("Girá BROWSE"), qsTr("para moverte")],
            [qsTr("Apretá BROWSE"), qsTr("entra o sale de la carpeta")],
            [qsTr("Mantené BROWSE"), qsTr("cola y listas del tema")],
            [qsTr("LOAD %1").arg(Style.deckLetter(root.defaultGroup())), qsTr("carga y cierra")]
        ]
    }
    Rectangle {
        id: loadBar

        anchors.bottom: parent.bottom
        width: parent.width
        height: root.wide ? 0 : 96
        visible: !root.wide
        color: Style.panel

        Rectangle {
            width: parent.width
            height: 1
            color: Qt.rgba(1, 1, 1, 0.07)
        }
        Row {
            x: 12
            y: 10
            spacing: 8

            Repeater {
                model: ["[Channel1]", "[Channel2]"]

                Rectangle {
                    required property string modelData
                    readonly property bool main: modelData === root.defaultGroup()

                    width: (loadBar.width - 24 - 8) / 2
                    height: 52
                    radius: Style.radiusPanel
                    color: main ? Style.deckColor(modelData) : "transparent"
                    border.width: main ? 0 : 1
                    border.color: Style.deckColor(modelData)
                    opacity: root.selectedRow >= 0 ? 1 : 0.45

                    Text {
                        anchors.centerIn: parent
                        color: parent.main ? Style.background : Style.text
                        font.family: Style.font
                        font.weight: Style.weightBold
                        font.pixelSize: Style.textBody
                        text: qsTr("Cargar en %1").arg(Style.deckLetter(parent.modelData))
                    }
                    MouseArea {
                        anchors.fill: parent
                        enabled: root.selectedRow >= 0
                        onClicked: root.load(root.selectedRow, parent.modelData)
                    }
                }
            }
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: Style.spaceMd
            color: Style.textSecondary
            font.family: Style.font
            font.weight: Style.weightMedium
            font.pixelSize: Style.textLabel
            text: root.pickedLists.length > 0 ? qsTr("También en: %1").arg(root.pickedLists.join(" · ")) : qsTr("Con la controladora: girá BROWSE y apretá LOAD")
        }
    }

    // Queue size for "Cola · n"
    QtObject {
        id: queueCount

        property int count: 0
    }

    CLMenu {
        id: sortMenu

        Repeater {
            model: [17, 2, 1, 15, 20, 13, 31]

            CLMenuItem {
                required property int modelData

                text: root.sortNames[modelData] + (root.sortId === modelData ? (root.sortAscending ? "  ↑" : "  ↓") : "")
                onTriggered: root.setSort(modelData, root.sortId === modelData ? !root.sortAscending : [1, 2, 15, 20].includes(modelData))
            }
        }
    }
    CLMenu {
        id: moreMenu

        CLMenuItem {
            text: qsTr("Separar stems de esta lista…")
            enabled: root.page && root.page.showTracks && trackView.count > 0
            onTriggered: stemsPopup.openFor("")
        }
        // Cutlab 1.32.1: streaming out of the menu for now (no streaming
        // in sets yet): the library is always the music of the phone
        CLMenuItem {
            text: qsTr("Elegir mis carpetas de música…")
            onTriggered: root.foldersRequested()
        }
        CLMenuItem {
            text: qsTr("Volver a escanear la biblioteca")
            onTriggered: Mixxx.Library.rescanLibrary()
        }
        CLMenuItem {
            text: qsTr("Llenar la cola con temas que pegan")
            onTriggered: root.fillQueue()
        }
        CLMenuItem {
            text: qsTr("Auto DJ…")
            onTriggered: root.autoDJRequested()
        }
        CLMenuItem {
            text: qsTr("Ajustes de la biblioteca…")
            onTriggered: root.settingsRequested()
        }
    }
    CLMenu {
        id: trackMenu

        property int row: -1
        property var track: null
        property var url: ""

        onClosed: Qt.inputMethod.hide()

        CLMenuItem {
            text: qsTr("Agregar a la cola")
            onTriggered: root.addToQueue(trackMenu.url, false)
        }
        CLMenuItem {
            text: qsTr("Tocar después (primero en la cola)")
            onTriggered: root.addToQueue(trackMenu.url, true)
        }
        CLMenuItem {
            text: qsTr("Agregar a…")
            onTriggered: Qt.callLater(root.openAddMenu)
        }
        CLMenuItem {
            text: qsTr("Cargar en A")
            onTriggered: root.load(trackMenu.row, "[Channel1]")
        }
        CLMenuItem {
            text: qsTr("Cargar en B")
            onTriggered: root.load(trackMenu.row, "[Channel2]")
        }
        CLMenuItem {
            text: qsTr("Escuchar en el preview")
            onTriggered: Mixxx.PlayerManager.getPlayer("[PreviewDeck1]").loadTrackFromLocationUrl(trackMenu.url, true)
        }
        CLMenuItem {
            text: qsTr("Separar stems…")
            onTriggered: stemsPopup.openFor(trackMenu.url)
        }
        CLMenuItem {
            text: qsTr("Analizar BPM y tono")
            enabled: trackMenu.track !== null
            onTriggered: Mixxx.Library.analyze(trackMenu.track)
        }
        // [AI-generated text, Claude (Anthropic) — start]
        // Cutlab 1.32.3: out of the list on screen (the file stays), or
        // deleted from the phone after asking
        // [AI-generated text, Claude (Anthropic) — end]
        CLMenuItem {
            readonly property bool canRemove: !!root.tracklist && root.tracklist.canRemoveFromList()
            text: qsTr("Quitar de esta lista")
            enabled: canRemove
            visible: canRemove
            height: canRemove ? implicitHeight : 0
            onTriggered: {
                if (root.tracklist.removeFromList(trackMenu.row)) {
                    root.toast(qsTr("Quitado de la lista (el archivo sigue en el teléfono)"));
                }
            }
        }
        CLMenuItem {
            text: qsTr("Borrar del teléfono…")
            enabled: trackMenu.url !== ""
            onTriggered: {
                deleteDialog.url = trackMenu.url;
                const info = root.tracklist ? root.tracklist.rowInfo(trackMenu.row) : ({});
                deleteDialog.name = info && info.title ? (info.artist ? info.artist + " · " : "") + info.title
                    : decodeURIComponent(trackMenu.url.toString().split("/").pop());
                Qt.callLater(deleteDialog.open);
            }
        }
    }

    // Cutlab 1.32.3: "Borrar del teléfono", asked first
    Popup {
        id: deleteDialog

        property var url: ""
        property string name: ""

        anchors.centerIn: parent
        width: Math.min(root.width - 40, 440)
        height: Math.min(implicitHeight, root.height - 2 * Style.spaceSm)
        margins: Style.spaceSm
        modal: true
        focus: true
        padding: Style.spaceLg
        closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside
        background: Rectangle {
            color: Style.panel
            radius: Style.radiusPanel
            border.width: 1
            border.color: Style.danger
        }

        contentItem: Column {
            spacing: 14

            Text {
                width: parent.width
                color: Style.text
                font.family: Style.font
                font.pixelSize: Style.textTitle
                font.weight: Style.weightBold
                text: qsTr("¿Borrar del teléfono?")
            }
            Text {
                width: parent.width
                wrapMode: Text.WordWrap
                color: Style.text
                font.family: Style.font
                font.pixelSize: Style.textBody
                text: deleteDialog.name
            }
            Text {
                width: parent.width
                wrapMode: Text.WordWrap
                color: Style.textSecondary
                font.family: Style.font
                font.pixelSize: Style.textBody
                text: qsTr("Se borra el archivo del teléfono y sale de la biblioteca y de todas las listas. No se puede deshacer.")
            }
            Row {
                anchors.right: parent.right
                spacing: 10

                CLButton {
                    width: 120
                    height: 44
                    text: qsTr("Cancelar")
                    onClicked: deleteDialog.close()
                }
                CLButton {
                    width: 120
                    height: 44
                    text: qsTr("Borrar")
                    lit: true
                    litColor: Style.danger
                    onClicked: {
                        const error = Mixxx.Cutlab.deleteTrackFile(deleteDialog.url);
                        deleteDialog.close();
                        if (error !== "") {
                            root.toast(error);
                            return;
                        }
                        root.toast(qsTr("Borrado del teléfono"));
                        root.refreshQuery();
                    }
                }
            }
        }
    }
    // "Agregar a…": a new list or crate with the track, or one of yours
    CLMenu {
        id: addMenu

        property var url: ""

        implicitWidth: 300
        onClosed: Qt.inputMethod.hide()

        CLMenuItem {
            text: qsTr("+ Nueva lista con este tema")
            onTriggered: root.newList("playlist", addMenu.url)
        }
        CLMenuItem {
            text: qsTr("+ Nueva caja con este tema")
            onTriggered: root.newList("crate", addMenu.url)
        }
        Repeater {
            model: root.allLists

            CLMenuItem {
                required property var modelData

                text: (modelData.kind === "crate" ? qsTr("Caja · %1") : qsTr("Lista · %1")).arg(modelData.name)
                onTriggered: root.addToList(modelData, addMenu.url)
            }
        }
    }

    // The name of a new list or crate, typed on the screen
    Popup {
        id: nameDialog

        property string kind: "playlist"
        property var url: ""

        anchors.centerIn: parent
        width: Math.min(root.width - 40, 420)
        height: Math.min(implicitHeight, root.height - 2 * Style.spaceSm)
        margins: Style.spaceSm
        modal: true
        focus: true
        padding: Style.spaceLg
        closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside
        onOpened: nameField.forceActiveFocus()
        onClosed: Qt.inputMethod.hide()
        background: Rectangle {
            color: Style.panel
            radius: Style.radiusPanel
            border.width: 1
            border.color: Style.buttonBorder
        }

        contentItem: Column {
            spacing: 14

            Text {
                color: Style.text
                font.family: Style.font
                font.pixelSize: Style.textTitle
                font.weight: Style.weightBold
                text: nameDialog.kind === "crate" ? qsTr("Nueva caja") : qsTr("Nueva lista")
            }
            Rectangle {
                width: parent.width
                height: 44
                radius: Style.radiusControl
                color: Style.raised

                TextField {
                    id: nameField

                    anchors.fill: parent
                    anchors.leftMargin: Style.spaceMd
                    anchors.rightMargin: Style.spaceMd
                    color: Style.text
                    font.family: Style.font
                    font.pixelSize: Style.textBody
                    placeholderText: nameDialog.kind === "crate" ? qsTr("Nombre de la caja") : qsTr("Nombre de la lista")
                    placeholderTextColor: Style.textSecondary
                    background: Item {
                    }
                    onAccepted: createButton.clicked()
                }
            }
            Row {
                anchors.right: parent.right
                spacing: 8

                CLButton {
                    width: 110
                    height: 44
                    text: qsTr("Cancelar")
                    fontSize: 14
                    fillColor: "transparent"
                    onClicked: nameDialog.close()
                }
                CLButton {
                    id: createButton

                    width: 110
                    height: 44
                    text: qsTr("Crear")
                    fontSize: 14
                    highlighted: true
                    textColor: Style.white
                    onClicked: {
                        const name = nameField.text.trim() !== "" ? nameField.text.trim()
                            : (nameDialog.kind === "crate" ? qsTr("Caja %1") : qsTr("Lista %1")).arg(Qt.formatDateTime(new Date(), "dd/MM HH:mm"));
                        nameDialog.close();
                        root.createList(nameDialog.kind, name, nameDialog.url);
                    }
                }
            }
        }
    }

    // A short message over the list, then it goes
    Rectangle {
        id: toastBox

        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: (root.wide ? hints.height : loadBar.height) + 16
        width: Math.min(root.width - 32, toastText.implicitWidth + 32)
        height: toastText.implicitHeight + 20
        radius: height / 2
        color: Style.raised
        border.width: 1
        border.color: Style.neutral
        visible: false
        z: 50

        Text {
            id: toastText

            anchors.centerIn: parent
            width: Math.min(implicitWidth, root.width - 64)
            color: Style.text
            font.family: Style.font
            font.pixelSize: Style.textBody
            font.weight: Style.weightMedium
            wrapMode: Text.WordWrap
            horizontalAlignment: Text.AlignHCenter
        }
        Timer {
            id: toastTimer

            interval: 2800
            onTriggered: toastBox.visible = false
        }
    }

    LibraryComponent.StemsPopup {
        id: stemsPopup

        trackList: root.tracklist
    }
}

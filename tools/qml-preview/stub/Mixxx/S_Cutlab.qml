pragma Singleton
import QtQuick
QtObject {
    property bool showMode: false
    signal lyricsReady(string group, string location, var lines, bool synced, string source, string status)
    function fetchLyricsFor(group, location, artist, title, duration) {
        lyricsReady(group, location, [
            {time: 0, text: "Primera linea de la letra"},
            {time: 40, text: "Aca suena la linea que toca ahora"},
            {time: 80, text: "Y esta es la que viene despues"},
            {time: 120, text: "Una mas"}], true, "lrclib", "");
    }
}

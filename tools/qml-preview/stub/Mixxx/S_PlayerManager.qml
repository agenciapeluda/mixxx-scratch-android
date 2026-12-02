pragma Singleton
import QtQuick
QtObject {
    function getPlayer(g) {
        return {currentTrack: {trackLocationUrl: "file:///music/a.mp3", artist: "Artista", title: "Tema", duration: 240, stemsModel: null}};
    }
}

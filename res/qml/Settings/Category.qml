import QtQuick
import Mixxx 1.0 as Mixxx

Mixxx.SettingGroup {
    id: root

    property int selectedIndex: 0
    // [AI-generated text, Claude (Anthropic) — start]
    // Cutlab 1.33.11: the settings on the grid of the phone. Every change is
    // saved when it is made (the shell saves it), so the page hides its own
    // bar of Reset / Discard / Save.
    property bool gridShell: false
    // [AI-generated text, Claude (Anthropic) — end]
    property list<string> tabs: []

    signal deactivated
}

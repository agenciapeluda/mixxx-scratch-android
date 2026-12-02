import QtQuick
Rectangle {
    property var group
    property var type
    color: "#0d0c1a"
    radius: 28
    enum Type { Filtered, RGB, Simple, HSV, Stacked }
}

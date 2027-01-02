import QtQuick
import QtQuick.Controls

Button {
    id: root

    property bool accent: false
    property bool danger: false

    implicitHeight: 36
    padding: 12
    font.pixelSize: 13
    font.weight: Font.Medium

    background: Rectangle {
        radius: 10
        color: root.down
            ? (root.accent ? "#1aaea8" : "#27384c")
            : root.accent ? "#178e8c"
            : root.danger ? "#4b2937" : "#1c293a"
        border.width: 1
        border.color: root.accent ? "#39d0c8"
            : root.danger ? "#754052" : "#34465d"
    }

    contentItem: Text {
        text: root.text
        color: root.enabled ? "#edf5f8" : "#657185"
        font: root.font
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideRight
    }
}

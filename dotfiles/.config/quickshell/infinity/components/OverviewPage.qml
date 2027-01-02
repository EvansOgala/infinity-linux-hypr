import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell.Hyprland

Item {
    id: root

    property var closePage

    ColumnLayout {
        anchors.fill: parent
        spacing: 10

        Label {
            text: "Workspaces"
            color: "#f1f6f8"
            font.pixelSize: 22
            font.bold: true
        }

        Label {
            text: "Choose a workspace to switch to."
            color: "#93a4b7"
        }

        ListView {
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            spacing: 5
            model: Hyprland.workspaces

            delegate: Rectangle {
                required property HyprlandWorkspace modelData

                width: ListView.view.width
                height: 44
                visible: modelData.id > 0
                radius: 10
                color: modelData.active ? "#1b434b" : "#141f2d"
                border.width: 1
                border.color: modelData.active ? "#2cb8b3" : "#27364a"

                Text {
                    anchors.fill: parent
                    anchors.leftMargin: 13
                    verticalAlignment: Text.AlignVCenter
                    text: modelData.name.length > 0
                        ? modelData.name : `Workspace ${modelData.id}`
                    color: "#e7eff4"
                }

                MouseArea {
                    anchors.fill: parent
                    onClicked: {
                        modelData.activate()
                        root.closePage()
                    }
                }
            }
        }
    }
}

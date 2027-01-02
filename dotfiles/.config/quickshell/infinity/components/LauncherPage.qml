import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import "."

Item {
    id: root

    property var applications: []
    property string searchQuery: ""
    property var closePage

    readonly property var filteredApplications: {
        const query = root.searchQuery.trim().toLowerCase()
        const entries = query.length === 0
            ? root.applications
            : root.applications.filter(entry =>
                `${entry.name} ${entry.genericName} ${entry.comment}`
                    .toLowerCase().includes(query))
        return entries.slice(0, 32)
    }

    function launchSelected() {
        const entry = applicationList.currentItem?.modelData
            ?? root.filteredApplications[0]
        if (!entry)
            return

        entry.execute()
        root.closePage()
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 14

        Label {
            text: "Find something"
            color: "#f1f6f8"
            font.pixelSize: 22
            font.bold: true
        }

        Label {
            text: "Search installed applications"
            color: "#93a4b7"
            font.pixelSize: 13
        }

        TextField {
            id: searchField
            Layout.fillWidth: true
            placeholderText: "Start typing an app name..."
            onTextEdited: root.searchQuery = text

            Keys.onPressed: event => {
                if (event.key === Qt.Key_Down) {
                    applicationList.currentIndex = Math.min(
                        applicationList.currentIndex + 1,
                        applicationList.count - 1
                    )
                    event.accepted = true
                } else if (event.key === Qt.Key_Up) {
                    applicationList.currentIndex = Math.max(
                        applicationList.currentIndex - 1,
                        0
                    )
                    event.accepted = true
                } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                    root.launchSelected()
                    event.accepted = true
                } else if (event.key === Qt.Key_Escape) {
                    root.closePage()
                    event.accepted = true
                }
            }

            Component.onCompleted: forceActiveFocus()
        }

        ListView {
            id: applicationList
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            spacing: 5
            model: root.filteredApplications
            currentIndex: count > 0 ? 0 : -1

            delegate: Rectangle {
                id: appRow
                required property var modelData
                required property int index

                width: applicationList.width
                height: 42
                radius: 10
                color: index === applicationList.currentIndex
                    ? "#21394b" : "transparent"

                Text {
                    anchors.fill: parent
                    anchors.leftMargin: 12
                    verticalAlignment: Text.AlignVCenter
                    text: appRow.modelData.name
                    color: "#e7eff4"
                    elide: Text.ElideRight
                }

                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    onEntered: applicationList.currentIndex = appRow.index
                    onClicked: {
                        appRow.modelData.execute()
                        root.closePage()
                    }
                }
            }

            Label {
                anchors.centerIn: parent
                visible: applicationList.count === 0
                text: "No matching applications"
                color: "#93a4b7"
            }
        }

        RowLayout {
            Layout.fillWidth: true

            Label {
                Layout.fillWidth: true
                text: "Enter to launch  |  Esc to close"
                color: "#7f91a5"
                font.pixelSize: 12
            }

            ActionButton {
                text: "All apps"
                onClicked: Quickshell.execDetached({
                    command: ["fuzzel", "--show", "drun"]
                })
            }
        }
    }
}

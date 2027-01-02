import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "."

Item {
    id: root

    property var settings
    property var closePage
    property string status: ""

    readonly property var modes: root.readModes()
    readonly property var modeNames: root.modes
        ? ["work", "gaming", "chill"].filter(name => root.modes[name] !== undefined)
        : []

    function readModes() {
        try {
            return JSON.parse(root.settings.focusModesJson)
        } catch (error) {
            console.error("Could not read saved focus modes:", error)
            return null
        }
    }

    function setStatus(message) {
        root.status = message
    }

    function saveWorkspaces(modeName, value) {
        const rawEntries = value.trim().length > 0
            ? value.split(",").map(entry => entry.trim())
            : []
        const workspaces = []

        for (const entry of rawEntries) {
            if (!/^\d+$/.test(entry)) {
                root.setStatus("Use comma-separated workspace numbers from 1 to 100.")
                return
            }
            const workspace = Number(entry)
            if (workspace < 1 || workspace > 100 || workspaces.includes(workspace)) {
                root.setStatus("Workspace numbers must be unique and between 1 and 100.")
                return
            }
            workspaces.push(workspace)
        }

        const updated = JSON.parse(JSON.stringify(root.modes))
        for (const otherName of Object.keys(updated)) {
            if (otherName !== modeName
                && updated[otherName].workspaces.some(workspace =>
                    workspaces.includes(workspace))) {
                root.setStatus(`A workspace can only belong to one mode (${otherName} already uses it).`)
                return
            }
        }

        updated[modeName].workspaces = workspaces
        root.settings.focusModesJson = JSON.stringify(updated)
        root.setStatus("Workspace assignments saved.")
    }

    function toggleDnd(modeName) {
        const updated = JSON.parse(JSON.stringify(root.modes))
        updated[modeName].doNotDisturb = !updated[modeName].doNotDisturb
        root.settings.focusModesJson = JSON.stringify(updated)
        root.setStatus("Notification preference saved.")
    }

    function resetModes() {
        root.settings.focusModesJson = JSON.stringify({
            work: { workspaces: [], doNotDisturb: true },
            gaming: { workspaces: [], doNotDisturb: true },
            chill: { workspaces: [], doNotDisturb: false }
        })
        root.settings.activeFocusMode = ""
        root.setStatus("Focus modes restored to defaults.")
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 12

        RowLayout {
            Layout.fillWidth: true

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 3

                Label {
                    text: "Focus modes"
                    color: "#f1f6f8"
                    font.pixelSize: 23
                    font.bold: true
                }

                Label {
                    text: "Assign workspaces and choose notification behavior."
                    color: "#93a4b7"
                    font.pixelSize: 12
                }
            }

            ActionButton {
                text: "Close"
                onClicked: root.closePage()
            }
        }

        Label {
            Layout.fillWidth: true
            visible: root.modes === null
            text: "Saved settings could not be read. Restore the defaults to continue."
            color: "#f4a2a2"
            wrapMode: Text.Wrap
        }

        ScrollView {
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            contentWidth: availableWidth

            ColumnLayout {
                width: parent.width
                spacing: 9

                Repeater {
                    model: root.modeNames

                    delegate: Rectangle {
                        id: modeCard
                        required property string modelData

                        Layout.fillWidth: true
                        implicitHeight: modeContent.implicitHeight + 22
                        radius: 13
                        color: "#121e2b"
                        border.width: 1
                        border.color: root.settings.activeFocusMode === modeCard.modelData
                            ? "#38c8bf" : "#27394c"

                        ColumnLayout {
                            id: modeContent
                            anchors.fill: parent
                            anchors.margins: 11
                            spacing: 8

                            RowLayout {
                                Layout.fillWidth: true

                                Label {
                                    Layout.fillWidth: true
                                    text: modeCard.modelData.charAt(0).toUpperCase()
                                        + modeCard.modelData.slice(1)
                                    color: "#eaf3f6"
                                    font.bold: true
                                    font.pixelSize: 16
                                }

                                Label {
                                    visible: root.settings.activeFocusMode === modeCard.modelData
                                    text: "ACTIVE"
                                    color: "#64d9d1"
                                    font.pixelSize: 10
                                    font.bold: true
                                }

                                ActionButton {
                                    text: root.modes[modeCard.modelData].doNotDisturb
                                        ? "DND on" : "DND off"
                                    onClicked: root.toggleDnd(modeCard.modelData)
                                }

                                ActionButton {
                                    text: "Activate"
                                    accent: true
                                    onClicked: root.settings.activeFocusMode =
                                        root.settings.activeFocusMode === modeCard.modelData
                                            ? "" : modeCard.modelData
                                }
                            }

                            RowLayout {
                                Layout.fillWidth: true

                                TextField {
                                    id: workspaceEditor
                                    Layout.fillWidth: true
                                    placeholderText: "Workspace numbers, e.g. 1, 2, 3"
                                    text: root.modes[modeCard.modelData].workspaces.join(", ")
                                }

                                ActionButton {
                                    text: "Save"
                                    onClicked: root.saveWorkspaces(
                                        modeCard.modelData,
                                        workspaceEditor.text
                                    )
                                }
                            }
                        }
                    }
                }
            }
        }

        Label {
            Layout.fillWidth: true
            visible: root.status.length > 0
            text: root.status
            color: root.status.includes("saved") || root.status.includes("restored")
                ? "#8fe1da" : "#f4a2a2"
            wrapMode: Text.Wrap
        }

        RowLayout {
            Layout.fillWidth: true

            Label {
                Layout.fillWidth: true
                text: "Unassigned workspaces keep the current mode."
                color: "#7f91a5"
                font.pixelSize: 11
                wrapMode: Text.Wrap
            }

            ActionButton {
                text: "Reset defaults"
                danger: true
                onClicked: root.resetModes()
            }
        }
    }
}

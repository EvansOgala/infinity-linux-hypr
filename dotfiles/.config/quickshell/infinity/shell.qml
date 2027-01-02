//@ pragma Env QT_QUICK_CONTROLS_STYLE=Basic

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtCore
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Services.Notifications
import Quickshell.Wayland
import "components"

ShellRoot {
    id: root

    property bool barVisible: true
    property string overlay: ""
    property date currentTime: new Date()
    property int timerDeadline: 0
    property int timerTick: 0
    property var toastNotification: null

    readonly property int timerRemainingSeconds: {
        const tick = root.timerTick
        return root.timerDeadline > 0
            ? Math.max(0, Math.ceil((root.timerDeadline - Date.now()) / 1000))
            : 0
    }

    readonly property bool doNotDisturb: {
        if (!preferences.activeFocusMode)
            return false

        try {
            const modes = JSON.parse(preferences.focusModesJson)
            return modes[preferences.activeFocusMode]?.doNotDisturb === true
        } catch (error) {
            console.error("Could not read focus mode notification settings:", error)
            return false
        }
    }

    readonly property var applications: Array.from(DesktopEntries.applications.values)
        .filter(entry => !entry.noDisplay && entry.name.length > 0)
        .sort((left, right) => left.name.localeCompare(right.name))

    readonly property var pageFiles: ({
        launcher: "components/LauncherPage.qml",
        overview: "components/OverviewPage.qml",
        controls: "components/ControlsPage.qml",
        now: "components/NowPage.qml",
        focus: "components/FocusModesPage.qml",
        notifications: "components/NotificationsPage.qml",
        assistant: "components/AssistantPage.qml",
        explore: "components/ExplorePage.qml"
    })

    Settings {
        id: preferences
        location: Qt.resolvedUrl(Quickshell.shellPath("settings.ini"))

        property string focusModesJson: JSON.stringify({
            work: { workspaces: [], doNotDisturb: true },
            gaming: { workspaces: [], doNotDisturb: true },
            chill: { workspaces: [], doNotDisturb: false }
        })
        property string activeFocusMode: ""
        property string weatherCity: ""
        property string chatModel: "openai/gpt-4o-mini"
    }

    function openPanel(name) {
        const page = root.pageFiles[name]
        if (!page) {
            console.error(`Unknown Infinity panel: ${name}`)
            return
        }

        root.overlay = name
        const properties = {
            closePage: function() {
                root.closePanel()
            }
        }

        if (name === "launcher")
            properties.applications = root.applications
        if (name === "now" || name === "focus" || name === "assistant"
            || name === "explore")
            properties.settings = preferences
        if (name === "now")
            properties.shell = root
        if (name === "notifications")
            properties.notificationServer = notificationServer

        pageLoader.setSource(page, properties)
    }

    function togglePanel(name) {
        if (root.overlay === name)
            root.closePanel()
        else
            root.openPanel(name)
    }

    function closePanel() {
        root.overlay = ""
        pageLoader.source = ""
    }

    function updateFocusForWorkspace(workspaceId) {
        try {
            const modes = JSON.parse(preferences.focusModesJson)
            for (const name of ["work", "gaming", "chill"]) {
                const assigned = modes[name]?.workspaces
                if (Array.isArray(assigned) && assigned.includes(workspaceId)) {
                    preferences.activeFocusMode = name
                    return
                }
            }
        } catch (error) {
            console.error("Could not apply focus mode for workspace:", error)
        }
    }

    function startTimer(minutes) {
        if (!Number.isInteger(minutes) || minutes < 1 || minutes > 180) {
            console.error("Infinity timer duration must be from 1 to 180 minutes.")
            return
        }
        root.timerDeadline = Date.now() + minutes * 60 * 1000
        root.timerTick++
    }

    function pulseTimer() {
        root.timerTick++
        if (root.timerDeadline > 0 && root.timerDeadline <= Date.now()) {
            root.timerDeadline = 0
            Quickshell.execDetached({
                command: ["notify-send", "Infinity timer", "Your timer is complete."]
            })
        }
    }

    onDoNotDisturbChanged: {
        if (root.doNotDisturb)
            root.toastNotification = null
    }

    Timer {
        interval: 30000
        repeat: true
        running: true
        onTriggered: root.currentTime = new Date()
    }

    Timer {
        interval: 1000
        repeat: true
        running: root.timerDeadline > 0
        onTriggered: root.pulseTimer()
    }

    Timer {
        id: toastTimeout
        interval: 6000
        onTriggered: root.toastNotification = null
    }

    NotificationServer {
        id: notificationServer
        imageSupported: false
        bodyImagesSupported: false
        bodyMarkupSupported: false
        actionsSupported: false
        persistenceSupported: false

        onNotification: notification => {
            notification.tracked = true
            const notifications = notificationServer.trackedNotifications.values
            if (notifications.length > 40)
                notifications[0].dismiss()

            if (!root.doNotDisturb) {
                root.toastNotification = notification
                toastTimeout.restart()
            }
        }
    }

    IpcHandler {
        target: "infinity"

        function toggleBar(): void {
            root.barVisible = !root.barVisible
        }

        function toggleLauncher(): void {
            root.togglePanel("launcher")
        }

        function toggleOverview(): void {
            root.togglePanel("overview")
        }

        function toggleControls(): void {
            root.togglePanel("controls")
        }

        function toggleNow(): void {
            root.togglePanel("now")
        }

        function toggleFocus(): void {
            root.togglePanel("focus")
        }

        function toggleNotifications(): void {
            root.togglePanel("notifications")
        }

        function toggleExplore(): void {
            root.togglePanel("explore")
        }

        function toggleAssistant(): void {
            root.togglePanel("assistant")
        }
    }

    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: barWindow
            required property ShellScreen modelData

            screen: modelData
            visible: root.barVisible
            implicitHeight: 48
            exclusiveZone: root.barVisible ? 48 : 0
            color: "transparent"

            WlrLayershell.namespace: "infinity-bar"
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
            anchors {
                top: true
                left: true
                right: true
            }

            Rectangle {
                anchors.fill: parent
                gradient: Gradient {
                    GradientStop { position: 0.0; color: "#f00e1723" }
                    GradientStop { position: 1.0; color: "#f014202e" }
                }
                border.color: "#253a4a"
                border.width: 1

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 14
                    anchors.rightMargin: 14
                    spacing: 7

                    Rectangle {
                        Layout.preferredWidth: 5
                        Layout.preferredHeight: 23
                        radius: 3
                        color: "#4cd5cd"
                    }

                    Label {
                        text: "INFINITY"
                        color: "#d8f4f1"
                        font.bold: true
                        font.pixelSize: 12
                    }

                    Repeater {
                        model: Hyprland.workspaces

                        delegate: Rectangle {
                            id: workspaceButton
                            required property HyprlandWorkspace modelData

                            readonly property bool shownOnMonitor:
                                modelData.id > 0
                                && modelData.monitor
                                && modelData.monitor.name === barWindow.modelData.name

                            Layout.preferredWidth: shownOnMonitor ? 32 : 0
                            Layout.preferredHeight: 29
                            visible: shownOnMonitor
                            radius: 9
                            color: modelData.active ? "#24515a" : "#192838"
                            border.width: modelData.active ? 1 : 0
                            border.color: "#45c9c0"

                            Label {
                                anchors.centerIn: parent
                                text: workspaceButton.modelData.name.length > 0
                                    ? workspaceButton.modelData.name
                                    : String(workspaceButton.modelData.id)
                                color: "#edf5f8"
                                font.pixelSize: 12
                            }

                            MouseArea {
                                anchors.fill: parent
                                onClicked: workspaceButton.modelData.activate()
                            }

                            Connections {
                                target: workspaceButton.modelData
                                function onActiveChanged() {
                                    if (workspaceButton.modelData.active)
                                        root.updateFocusForWorkspace(
                                            workspaceButton.modelData.id
                                        )
                                }
                            }
                        }
                    }

                    Item {
                        Layout.fillWidth: true
                    }

                    ActionButton {
                        text: "Apps"
                        onClicked: root.togglePanel("launcher")
                    }
                    ActionButton {
                        text: "Now"
                        onClicked: root.togglePanel("now")
                    }
                    ActionButton {
                        text: preferences.activeFocusMode
                            ? preferences.activeFocusMode.charAt(0).toUpperCase()
                                + preferences.activeFocusMode.slice(1)
                            : "Focus"
                        accent: root.doNotDisturb
                        onClicked: root.togglePanel("focus")
                    }
                    ActionButton {
                        text: "Alerts"
                        onClicked: root.togglePanel("notifications")
                    }
                    ActionButton {
                        text: "More"
                        onClicked: root.togglePanel("controls")
                    }

                    Label {
                        text: Qt.formatDateTime(root.currentTime, "ddd d MMM  HH:mm")
                        color: "#d9e4e9"
                        font.pixelSize: 12
                    }
                }
            }
        }
    }

    PanelWindow {
        id: overlayWindow

        screen: Quickshell.screens[0]
        visible: root.overlay.length > 0
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        exclusiveZone: 0

        WlrLayershell.namespace: "infinity-overlay"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: root.overlay === "launcher"
            || root.overlay === "assistant"
                ? WlrKeyboardFocus.Exclusive
                : root.overlay.length > 0
                    ? WlrKeyboardFocus.OnDemand
                    : WlrKeyboardFocus.None

        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }

        Rectangle {
            anchors.fill: parent
            color: "#b509111b"

            MouseArea {
                anchors.fill: parent
                onClicked: root.closePanel()
            }
        }

        Rectangle {
            id: overlayCard
            anchors.centerIn: parent
            width: Math.min(parent.width - 36, 900)
            height: Math.min(parent.height - 56, 700)
            radius: 22
            color: "#f00f1926"
            border.color: "#2d4558"
            border.width: 1
            z: 1

            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.NoButton
            }

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 18
                spacing: 12

                RowLayout {
                    Layout.fillWidth: true

                    Rectangle {
                        Layout.preferredWidth: 5
                        Layout.preferredHeight: 24
                        radius: 3
                        color: "#4cd5cd"
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 1

                        Label {
                            text: "INFINITY"
                            color: "#eaf6f5"
                            font.bold: true
                            font.pixelSize: 14
                        }

                        Label {
                            text: "A calm control space"
                            color: "#7890a3"
                            font.pixelSize: 10
                        }
                    }

                    ActionButton {
                        text: "Close"
                        onClicked: root.closePanel()
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6

                    ActionButton {
                        Layout.fillWidth: true
                        text: "Now"
                        accent: root.overlay === "now"
                        onClicked: root.openPanel("now")
                    }
                    ActionButton {
                        Layout.fillWidth: true
                        text: "Focus"
                        accent: root.overlay === "focus"
                        onClicked: root.openPanel("focus")
                    }
                    ActionButton {
                        Layout.fillWidth: true
                        text: "Alerts"
                        accent: root.overlay === "notifications"
                        onClicked: root.openPanel("notifications")
                    }
                    ActionButton {
                        Layout.fillWidth: true
                        text: "Explore"
                        accent: root.overlay === "explore"
                        onClicked: root.openPanel("explore")
                    }
                    ActionButton {
                        Layout.fillWidth: true
                        text: "Assistant"
                        accent: root.overlay === "assistant"
                        onClicked: root.openPanel("assistant")
                    }
                    ActionButton {
                        Layout.fillWidth: true
                        text: "Apps"
                        accent: root.overlay === "launcher"
                        onClicked: root.openPanel("launcher")
                    }
                    ActionButton {
                        Layout.fillWidth: true
                        text: "Workspaces"
                        accent: root.overlay === "overview"
                        onClicked: root.openPanel("overview")
                    }
                    ActionButton {
                        Layout.fillWidth: true
                        text: "Controls"
                        accent: root.overlay === "controls"
                        onClicked: root.openPanel("controls")
                    }
                }

                Loader {
                    id: pageLoader
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                }
            }
        }
    }

    PanelWindow {
        id: toastWindow

        screen: Quickshell.screens[0]
        visible: root.toastNotification !== null && root.overlay.length === 0
        implicitWidth: Math.min(390, (screen ? screen.width : 420) - 36)
        implicitHeight: toastCard.implicitHeight
        color: "transparent"
        exclusiveZone: 0

        WlrLayershell.namespace: "infinity-notification-toast"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
        anchors {
            top: true
            right: true
        }
        margins {
            top: 16
            right: 16
        }

        Rectangle {
            id: toastCard
            width: toastWindow.width
            implicitHeight: toastContent.implicitHeight + 26
            radius: 15
            color: "#f0121e2b"
            border.color: "#37616a"
            border.width: 1

            ColumnLayout {
                id: toastContent
                anchors.fill: parent
                anchors.margins: 13
                spacing: 6

                RowLayout {
                    Layout.fillWidth: true

                    Label {
                        Layout.fillWidth: true
                        text: root.toastNotification
                            ? root.toastNotification.appName || "Notification"
                            : ""
                        color: "#70d5ce"
                        font.pixelSize: 11
                        elide: Text.ElideRight
                    }

                    ActionButton {
                        text: "Dismiss"
                        onClicked: {
                            if (root.toastNotification)
                                root.toastNotification.dismiss()
                            root.toastNotification = null
                        }
                    }
                }

                Label {
                    Layout.fillWidth: true
                    text: root.toastNotification
                        ? root.toastNotification.summary || ""
                        : ""
                    color: "#edf5f8"
                    font.bold: true
                    wrapMode: Text.Wrap
                    textFormat: Text.PlainText
                    maximumLineCount: 2
                    elide: Text.ElideRight
                }

                Label {
                    Layout.fillWidth: true
                    visible: root.toastNotification
                        && !!root.toastNotification.body
                    text: root.toastNotification
                        ? root.toastNotification.body || ""
                        : ""
                    color: "#a6b7c4"
                    wrapMode: Text.Wrap
                    textFormat: Text.PlainText
                    maximumLineCount: 5
                    elide: Text.ElideRight
                }
            }
        }
    }
}

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "."

Item {
    id: root

    property var notificationServer
    property var closePage

    function clearHistory() {
        if (!root.notificationServer)
            return
        const notifications = root.notificationServer.trackedNotifications.values.slice()
        for (const notification of notifications)
            notification.dismiss()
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
                    text: "Notifications"
                    color: "#f1f6f8"
                    font.pixelSize: 23
                    font.bold: true
                }

                Label {
                    text: root.notificationServer
                        ? `${root.notificationServer.trackedNotifications.values.length} saved · maximum 40`
                        : "Notification service unavailable"
                    color: "#93a4b7"
                    font.pixelSize: 12
                }
            }

            ActionButton {
                text: "Clear all"
                danger: true
                onClicked: root.clearHistory()
            }

            ActionButton {
                text: "Close"
                onClicked: root.closePage()
            }
        }

        ListView {
            id: notificationList
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            spacing: 7
            model: root.notificationServer
                ? root.notificationServer.trackedNotifications : []

            delegate: Rectangle {
                id: notificationCard
                required property var modelData

                width: notificationList.width
                implicitHeight: notificationContent.implicitHeight + 22
                radius: 12
                color: "#121e2b"
                border.color: "#27394c"
                border.width: 1

                ColumnLayout {
                    id: notificationContent
                    anchors.fill: parent
                    anchors.margins: 11
                    spacing: 6

                    RowLayout {
                        Layout.fillWidth: true

                        Label {
                            Layout.fillWidth: true
                            text: notificationCard.modelData.appName
                                || "Notification"
                            color: "#70d5ce"
                            font.pixelSize: 11
                            elide: Text.ElideRight
                        }

                        ActionButton {
                            text: "Dismiss"
                            onClicked: notificationCard.modelData.dismiss()
                        }
                    }

                    Label {
                        Layout.fillWidth: true
                        text: notificationCard.modelData.summary || ""
                        color: "#e7eff4"
                        font.bold: true
                        wrapMode: Text.Wrap
                        textFormat: Text.PlainText
                        maximumLineCount: 3
                        elide: Text.ElideRight
                    }

                    Label {
                        Layout.fillWidth: true
                        visible: !!notificationCard.modelData.body
                        text: notificationCard.modelData.body || ""
                        color: "#9fb0be"
                        wrapMode: Text.Wrap
                        textFormat: Text.PlainText
                        maximumLineCount: 8
                        elide: Text.ElideRight
                    }
                }
            }

            Label {
                anchors.centerIn: parent
                visible: notificationList.count === 0
                text: "You're all caught up."
                color: "#718499"
            }
        }
    }
}

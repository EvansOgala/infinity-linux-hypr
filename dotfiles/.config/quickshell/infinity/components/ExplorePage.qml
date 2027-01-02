import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import "."

Item {
    id: root

    property var settings
    property var closePage
    property string selectedTab: "crypto"
    property string query: ""

    function fetchSelected() {
        if (root.selectedTab === "crypto") {
            exploreRequest.action = "crypto"
            exploreRequest.arguments = []
        } else {
            exploreRequest.action = root.selectedTab
            exploreRequest.arguments = [root.query.trim()]
        }
        exploreRequest.start()
    }

    ServiceRequest {
        id: exploreRequest
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 11

        RowLayout {
            Layout.fillWidth: true

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 3

                Label {
                    text: "Explore"
                    color: "#f1f6f8"
                    font.pixelSize: 23
                    font.bold: true
                }

                Label {
                    text: "Manual searches, text-only results, no image previews."
                    color: "#93a4b7"
                    font.pixelSize: 12
                }
            }

            ActionButton {
                text: "Close"
                onClicked: root.closePage()
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 7

            ActionButton {
                Layout.fillWidth: true
                text: "Crypto"
                accent: root.selectedTab === "crypto"
                onClicked: root.selectedTab = "crypto"
            }
            ActionButton {
                Layout.fillWidth: true
                text: "Safe booru"
                accent: root.selectedTab === "booru"
                onClicked: root.selectedTab = "booru"
            }
            ActionButton {
                Layout.fillWidth: true
                text: "Manga"
                accent: root.selectedTab === "manga"
                onClicked: root.selectedTab = "manga"
            }
        }

        RowLayout {
            Layout.fillWidth: true
            visible: root.selectedTab !== "crypto"
            spacing: 8

            TextField {
                id: queryInput
                Layout.fillWidth: true
                placeholderText: root.selectedTab === "booru"
                    ? "Safe tags, e.g. landscape sunset"
                    : "Manga title"
                text: root.query
                onTextEdited: root.query = text
                onAccepted: root.fetchSelected()
            }

            ActionButton {
                text: exploreRequest.busy ? "Searching..." : "Search"
                enabled: !exploreRequest.busy
                accent: true
                onClicked: root.fetchSelected()
            }
        }

        RowLayout {
            Layout.fillWidth: true
            visible: root.selectedTab === "crypto"

            Label {
                Layout.fillWidth: true
                text: "BTC · ETH · SOL prices in USD"
                color: "#b6c7d2"
            }

            ActionButton {
                text: exploreRequest.busy ? "Loading..." : "Refresh"
                enabled: !exploreRequest.busy
                accent: true
                onClicked: root.fetchSelected()
            }
        }

        Label {
            Layout.fillWidth: true
            visible: root.selectedTab === "booru"
            text: "Safe-only Danbooru search. Results open in your browser; images are not loaded in the shell."
            color: "#7f91a5"
            font.pixelSize: 11
            wrapMode: Text.Wrap
        }

        Label {
            Layout.fillWidth: true
            visible: exploreRequest.error.length > 0
            text: exploreRequest.error
            color: "#f4a2a2"
            wrapMode: Text.Wrap
        }

        ListView {
            id: results
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            spacing: 6
            model: exploreRequest.response
                ? exploreRequest.response.items || [] : []

            delegate: Rectangle {
                id: resultRow
                required property var modelData

                width: results.width
                height: 54
                radius: 10
                color: "#121e2b"
                border.color: "#27394c"
                border.width: 1

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 12
                    anchors.rightMargin: 10
                    spacing: 8

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 3

                        Label {
                            Layout.fillWidth: true
                            text: resultRow.modelData.symbol
                                ? `${resultRow.modelData.symbol}  $${Number(resultRow.modelData.price).toLocaleString()}`
                                : resultRow.modelData.title
                            color: "#e5eff4"
                            elide: Text.ElideRight
                        }

                        Label {
                            Layout.fillWidth: true
                            visible: !!resultRow.modelData.status
                            text: resultRow.modelData.status || ""
                            color: "#8195a8"
                            font.pixelSize: 11
                        }
                    }

                    ActionButton {
                        visible: !!resultRow.modelData.url
                        text: "Open"
                        onClicked: Quickshell.execDetached({
                            command: ["xdg-open", resultRow.modelData.url]
                        })
                    }
                }
            }

            Label {
                anchors.centerIn: parent
                visible: results.count === 0 && !exploreRequest.busy
                    && exploreRequest.error.length === 0
                text: "Choose a tab and run a search."
                color: "#718499"
            }
        }
    }

}

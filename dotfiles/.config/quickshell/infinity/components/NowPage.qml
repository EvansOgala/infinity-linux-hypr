import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import "."

Item {
    id: root

    property var settings
    property var shell
    property var closePage
    property string cityDraft: settings ? settings.weatherCity : ""

    function describeWeather(code) {
        if (code === 0)
            return "Clear sky"
        if (code <= 3)
            return "Partly cloudy"
        if (code <= 48)
            return "Fog"
        if (code <= 67)
            return "Rain"
        if (code <= 77)
            return "Snow"
        if (code <= 82)
            return "Showers"
        if (code <= 86)
            return "Snow showers"
        if (code >= 95)
            return "Thunderstorms"
        return "Current conditions"
    }

    function refreshWeather() {
        root.cityDraft = cityInput.text.trim()
        root.settings.weatherCity = root.cityDraft
        weatherRequest.arguments = [root.cityDraft]
        weatherRequest.start()
    }

    ServiceRequest {
        id: weatherRequest
        action: "weather"
    }

    ServiceRequest {
        id: statsRequest
        action: "system"
    }

    ServiceRequest {
        id: mediaRequest
        action: "media"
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
                    text: "Now"
                    color: "#f1f6f8"
                    font.pixelSize: 24
                    font.bold: true
                }

                Label {
                    text: Qt.formatDateTime(root.shell.currentTime, "dddd, d MMMM  |  HH:mm")
                    color: "#93a4b7"
                    font.pixelSize: 13
                }
            }

            ActionButton {
                text: "Close"
                onClicked: root.closePage()
            }
        }

        ScrollView {
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            contentWidth: availableWidth

            ColumnLayout {
                width: parent.width
                spacing: 12

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: weatherContent.implicitHeight + 26
                    radius: 14
                    color: "#121e2b"
                    border.color: "#27394c"
                    border.width: 1

                    ColumnLayout {
                        id: weatherContent
                        anchors.fill: parent
                        anchors.margins: 13
                        spacing: 9

                        RowLayout {
                            Layout.fillWidth: true

                            Label {
                                Layout.fillWidth: true
                                text: "Weather"
                                color: "#eaf3f6"
                                font.bold: true
                                font.pixelSize: 15
                            }

                            TextField {
                                id: cityInput
                                Layout.preferredWidth: 170
                                placeholderText: "City"
                                text: root.cityDraft
                                onTextEdited: root.cityDraft = text
                                onAccepted: root.refreshWeather()
                            }

                            ActionButton {
                                id: weatherButton
                                text: weatherRequest.busy ? "Loading" : "Refresh"
                                enabled: !weatherRequest.busy
                                accent: true
                                onClicked: root.refreshWeather()
                            }
                        }

                        Label {
                            Layout.fillWidth: true
                            visible: weatherRequest.response !== null
                            text: weatherRequest.response
                                ? `${weatherRequest.response.city}${weatherRequest.response.country ? ", " + weatherRequest.response.country : ""}  |  ${root.describeWeather(weatherRequest.response.weatherCode)}  |  ${weatherRequest.response.temperature}°C`
                                : ""
                            color: "#d8e8ee"
                            wrapMode: Text.Wrap
                        }

                        Label {
                            Layout.fillWidth: true
                            visible: weatherRequest.response === null
                                && weatherRequest.error.length === 0
                                && !weatherRequest.busy
                            text: "Enter a city and press Refresh for current conditions."
                            color: "#8195a8"
                            font.pixelSize: 12
                            wrapMode: Text.Wrap
                        }

                        Label {
                            Layout.fillWidth: true
                            visible: weatherRequest.response !== null
                            text: weatherRequest.response
                                ? `Feels like ${weatherRequest.response.feelsLike}°C  ·  High ${weatherRequest.response.high}°  ·  Low ${weatherRequest.response.low}°  ·  Wind ${weatherRequest.response.windSpeed} km/h`
                                : ""
                            color: "#8fa4b6"
                            font.pixelSize: 12
                            wrapMode: Text.Wrap
                        }

                        Label {
                            Layout.fillWidth: true
                            visible: weatherRequest.error.length > 0
                            text: weatherRequest.error
                            color: "#f4a2a2"
                            wrapMode: Text.Wrap
                        }
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 12

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        Layout.preferredWidth: 1
                        implicitHeight: 150
                        radius: 14
                        color: "#121e2b"
                        border.color: "#27394c"
                        border.width: 1

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: 13
                            spacing: 8

                            Label {
                                text: "Focus timer"
                                color: "#eaf3f6"
                                font.bold: true
                                font.pixelSize: 15
                            }

                            Label {
                                Layout.fillHeight: true
                                verticalAlignment: Text.AlignVCenter
                                text: root.shell.timerRemainingSeconds > 0
                                    ? `${Math.floor(root.shell.timerRemainingSeconds / 60)}:${String(root.shell.timerRemainingSeconds % 60).padStart(2, "0")} remaining`
                                    : "Set a short timer"
                                color: "#8fe1da"
                                font.pixelSize: 17
                            }

                            RowLayout {
                                Layout.fillWidth: true

                                ActionButton {
                                    Layout.fillWidth: true
                                    text: "5 min"
                                    onClicked: root.shell.startTimer(5)
                                }
                                ActionButton {
                                    Layout.fillWidth: true
                                    text: "15 min"
                                    onClicked: root.shell.startTimer(15)
                                }
                                ActionButton {
                                    Layout.fillWidth: true
                                    text: "30 min"
                                    onClicked: root.shell.startTimer(30)
                                }
                            }
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        Layout.preferredWidth: 1
                        implicitHeight: 150
                        radius: 14
                        color: "#121e2b"
                        border.color: "#27394c"
                        border.width: 1

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: 13
                            spacing: 8

                            Label {
                                text: "Now playing"
                                color: "#eaf3f6"
                                font.bold: true
                                font.pixelSize: 15
                            }

                            Label {
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                verticalAlignment: Text.AlignVCenter
                                text: mediaRequest.response
                                    ? mediaRequest.response.track
                                    : mediaRequest.busy ? "Checking player..."
                                    : "No track loaded"
                                color: "#d8e8ee"
                                elide: Text.ElideRight
                                wrapMode: Text.Wrap
                            }

                            RowLayout {
                                Layout.fillWidth: true

                                ActionButton {
                                    text: "Prev"
                                    onClicked: Quickshell.execDetached({
                                        command: ["playerctl", "previous"]
                                    })
                                }
                                ActionButton {
                                    text: "Play / Pause"
                                    accent: true
                                    onClicked: Quickshell.execDetached({
                                        command: ["playerctl", "play-pause"]
                                    })
                                }
                                ActionButton {
                                    text: "Next"
                                    onClicked: Quickshell.execDetached({
                                        command: ["playerctl", "next"]
                                    })
                                }
                                ActionButton {
                                    text: "Refresh"
                                    onClicked: mediaRequest.start()
                                }
                            }
                        }
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 12

                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: 190
                        radius: 14
                        color: "#121e2b"
                        border.color: "#27394c"
                        border.width: 1

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: 13
                            spacing: 7

                            Label {
                                text: Qt.formatDate(new Date(), "MMMM yyyy")
                                color: "#eaf3f6"
                                font.bold: true
                            }

                            MonthGrid {
                                id: monthGrid
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                month: new Date().getMonth()
                                year: new Date().getFullYear()
                                delegate: Text {
                                    required property var model
                                    horizontalAlignment: Text.AlignHCenter
                                    verticalAlignment: Text.AlignVCenter
                                    text: model.month === monthGrid.month ? model.day : ""
                                    color: model.today ? "#58d5cc" : "#aec0ce"
                                    font.bold: model.today
                                    font.pixelSize: 11
                                }
                            }
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: 190
                        radius: 14
                        color: "#121e2b"
                        border.color: "#27394c"
                        border.width: 1

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: 13
                            spacing: 9

                            RowLayout {
                                Layout.fillWidth: true

                                Label {
                                    Layout.fillWidth: true
                                    text: "System"
                                    color: "#eaf3f6"
                                    font.bold: true
                                }

                                ActionButton {
                                    text: statsRequest.busy ? "..." : "Refresh"
                                    enabled: !statsRequest.busy
                                    onClicked: statsRequest.start()
                                }
                            }

                            Label {
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                verticalAlignment: Text.AlignVCenter
                                text: statsRequest.response
                                    ? `Memory ${statsRequest.response.memoryUsedPercent}%  ·  ${statsRequest.response.memoryUsedGiB} / ${statsRequest.response.memoryTotalGiB} GiB\nLoad average ${Number(statsRequest.response.loadAverage).toFixed(2)}`
                                    : statsRequest.error.length > 0
                                        ? statsRequest.error
                                        : statsRequest.busy ? "Reading system stats..."
                                            : "System stats are loaded on request."
                                color: statsRequest.error.length > 0 ? "#f4a2a2" : "#b9c9d4"
                                wrapMode: Text.Wrap
                            }
                        }
                    }
                }
            }
        }
    }

    Component.onCompleted: {
        statsRequest.start()
        mediaRequest.start()
    }
}

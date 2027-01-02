import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import "."

Item {
    id: root

    property var closePage

    ColumnLayout {
        anchors.fill: parent
        spacing: 14

        Label {
            text: "Quick controls"
            color: "#f1f6f8"
            font.pixelSize: 22
            font.bold: true
        }

        Label {
            text: "Open tools only when you need them."
            color: "#93a4b7"
        }

        RowLayout {
            Layout.fillWidth: true

            ActionButton {
                Layout.fillWidth: true
                text: "Audio"
                onClicked: Quickshell.execDetached({ command: ["pavucontrol"] })
            }
            ActionButton {
                Layout.fillWidth: true
                text: "Wi-Fi"
                onClicked: Quickshell.execDetached({
                    command: ["nm-connection-editor"]
                })
            }
            ActionButton {
                Layout.fillWidth: true
                text: "Bluetooth"
                onClicked: Quickshell.execDetached({
                    command: ["blueman-manager"]
                })
            }
        }

        RowLayout {
            Layout.fillWidth: true

            ActionButton {
                Layout.fillWidth: true
                text: "Previous"
                onClicked: Quickshell.execDetached({
                    command: ["playerctl", "previous"]
                })
            }
            ActionButton {
                Layout.fillWidth: true
                text: "Play / Pause"
                onClicked: Quickshell.execDetached({
                    command: ["playerctl", "play-pause"]
                })
            }
            ActionButton {
                Layout.fillWidth: true
                text: "Next"
                onClicked: Quickshell.execDetached({
                    command: ["playerctl", "next"]
                })
            }
        }

        GridLayout {
            Layout.fillWidth: true
            columns: 2

            ActionButton {
                Layout.fillWidth: true
                text: "Toggle theme"
                onClicked: Quickshell.execDetached({
                    command: [
                        "bash", "-lc",
                        "\"$HOME/.config/hypr/theme/scripts/system-theme.sh\" switch"
                    ]
                })
            }
            ActionButton {
                Layout.fillWidth: true
                text: "Wallpaper folder"
                onClicked: Quickshell.execDetached({
                    command: [
                        "bash", "-lc", "thunar \"$HOME/.config/wallpapers/custom\""
                    ]
                })
            }
            ActionButton {
                Layout.fillWidth: true
                text: "Random wallpaper"
                onClicked: Quickshell.execDetached({
                    command: [
                        "bash", "-lc",
                        "monitor=\"$(hyprctl monitors -j | jq -r '.[] | select(.focused == true) | .name')\" && workspace=\"$(hyprctl activeworkspace -j | jq -r '.id')\" && \"$HOME/.config/hypr/wallpaper-daemon/set-wallpaper.sh\" \"$workspace\" \"$monitor\""
                    ]
                })
            }
            ActionButton {
                Layout.fillWidth: true
                text: "Clipboard history"
                onClicked: Quickshell.execDetached({
                    command: [
                        "bash", "-lc",
                        "cliphist list | fuzzel --dmenu | cliphist decode | wl-copy"
                    ]
                })
            }
        }

        RowLayout {
            Layout.fillWidth: true

            ActionButton {
                text: "Notes"
                onClicked: Quickshell.execDetached({
                    command: [
                        "bash", "-lc",
                        "mkdir -p \"$HOME/Documents\" && touch \"$HOME/Documents/Infinity-Notes.txt\" && xdg-open \"$HOME/Documents/Infinity-Notes.txt\""
                    ]
                })
            }
            Item {
                Layout.fillWidth: true
            }
            ActionButton {
                text: "Close"
                onClicked: root.closePage()
            }
        }
    }
}

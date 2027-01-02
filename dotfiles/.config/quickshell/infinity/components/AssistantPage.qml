import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import "."

Item {
    id: root

    property var settings
    property var closePage
    property string apiKey: ""
    property string modelDraft: settings ? settings.chatModel : "openai/gpt-4o-mini"
    property string messageDraft: ""
    property var messages: []

    function sendMessage() {
        const message = root.messageDraft.trim()
        if (message.length === 0 || chatRequest.busy)
            return
        if (message.length > 4000) {
            chatRequest.error = "Keep each message under 4000 characters."
            return
        }

        const history = root.messages.slice(-11).concat([
            { role: "user", content: message }
        ])
        root.messages = history
        root.messageDraft = ""
        root.settings.chatModel = root.modelDraft.trim()
        chatRequest.action = "chat"
        chatRequest.arguments = [root.modelDraft.trim(), JSON.stringify(history)]
        chatRequest.environment = root.apiKey.trim().length > 0
            ? { OPENROUTER_API_KEY: root.apiKey.trim() }
            : ({})
        chatRequest.start()
    }

    ServiceRequest {
        id: chatRequest

        onCompleted: result => {
            root.messages = root.messages.concat([
                { role: "assistant", content: result.answer }
            ]).slice(-12)
        }
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 10

        RowLayout {
            Layout.fillWidth: true

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 3

                Label {
                    text: "Assistant"
                    color: "#f1f6f8"
                    font.pixelSize: 23
                    font.bold: true
                }

                Label {
                    text: "OpenRouter-compatible chat. Nothing is stored by this panel."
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
            spacing: 8

            TextField {
                id: apiKeyField
                Layout.fillWidth: true
                placeholderText: "OpenRouter API key (session only)"
                echoMode: TextInput.Password
                text: root.apiKey
                onTextEdited: root.apiKey = text
            }

            TextField {
                Layout.preferredWidth: 210
                placeholderText: "provider/model"
                text: root.modelDraft
                onTextEdited: root.modelDraft = text
            }
        }

        Label {
            Layout.fillWidth: true
            text: "Your prompt is sent to OpenRouter only when you press Send. The key is kept in memory and passed to the request process without being saved."
            color: "#8195a8"
            font.pixelSize: 11
            wrapMode: Text.Wrap
        }

        ListView {
            id: conversation
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            spacing: 8
            model: root.messages
            onCountChanged: positionViewAtEnd()

            delegate: Rectangle {
                required property var modelData

                width: conversation.width
                implicitHeight: messageText.implicitHeight + 22
                radius: 11
                color: modelData.role === "user" ? "#183b43" : "#141f2d"
                border.color: modelData.role === "user" ? "#245d61" : "#27394c"
                border.width: 1

                Text {
                    id: messageText
                    anchors.fill: parent
                    anchors.margins: 11
                    text: modelData.content
                    color: "#dce9ef"
                    wrapMode: Text.Wrap
                    textFormat: Text.PlainText
                    font.pixelSize: 13
                }
            }

            Label {
                anchors.centerIn: parent
                visible: conversation.count === 0
                text: "Ask a question to start a session."
                color: "#718499"
            }
        }

        Label {
            Layout.fillWidth: true
            visible: chatRequest.error.length > 0
            text: chatRequest.error
            color: "#f4a2a2"
            wrapMode: Text.Wrap
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            TextArea {
                id: messageInput
                Layout.fillWidth: true
                Layout.preferredHeight: 72
                placeholderText: "Write a message..."
                wrapMode: TextEdit.Wrap
                text: root.messageDraft
                onTextChanged: {
                    if (root.messageDraft !== text)
                        root.messageDraft = text
                }
                Keys.onPressed: event => {
                    if (event.key === Qt.Key_Return && event.modifiers & Qt.ControlModifier) {
                        root.sendMessage()
                        event.accepted = true
                    }
                }
            }

            ActionButton {
                text: chatRequest.busy ? "Sending..." : "Send"
                enabled: !chatRequest.busy
                accent: true
                onClicked: root.sendMessage()
            }
        }
    }

    Component.onDestruction: root.apiKey = ""
}

import QtQuick
import Quickshell
import Quickshell.Io

Item {
    id: root

    property string action: ""
    property var arguments: []
    property var environment: ({})
    property bool busy: false
    property var response: null
    property string error: ""

    signal completed(var result)

    function start() {
        if (root.busy || root.action.length === 0)
            return

        root.response = null
        root.error = ""
        root.busy = true

        const command = [
            "python3",
            Quickshell.shellPath("scripts/features.py"),
            root.action
        ]
        for (const argument of root.arguments)
            command.push(String(argument))

        requestProcess.command = command
        requestProcess.environment = root.environment
        requestProcess.running = true
    }

    function receive(output) {
        try {
            const result = JSON.parse(output)
            if (result.error) {
                root.error = result.error
                return
            }

            root.response = result
            root.completed(result)
        } catch (error) {
            root.error = "Could not read the service response."
            console.error("Infinity service response was invalid:", error)
        }
    }

    Process {
        id: requestProcess
        command: []

        stdout: StdioCollector {
            onStreamFinished: root.receive(text)
        }

        onExited: (exitCode, exitStatus) => {
            root.busy = false
            if (exitCode !== 0 && root.error.length === 0) {
                root.error = `Service exited with status ${exitCode}.`
                console.error("Infinity feature service failed:", exitStatus)
            }
        }
    }
}

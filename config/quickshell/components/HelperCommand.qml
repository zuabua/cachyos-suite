import QtQuick
import Quickshell
import Quickshell.Io

Item {
    id: root

    property string helper: ""
    property string program: ""
    property string errorPrefix: ""
    property string failureMessage: "Command failed."
    property string parseFailureMessage: "The command response could not be read."
    property string emptyJson: "{}"
    property bool parseJson: true
    property bool trimOutput: true
    property bool stdinEnabled: false
    property bool finalizing: false
    readonly property bool running: commandProcess.running || finalizing
    readonly property string helperRoot: {
        const projectRoot = Quickshell.env("COZY_PROJECT_ROOT") || "";
        return projectRoot.length > 0
            ? projectRoot + "/bin"
            : Quickshell.env("HOME") + "/.local/bin";
    }

    property string pendingInput: ""
    property string stdoutText: ""
    property string stderrText: ""
    property int pendingExitCode: 0

    signal succeeded(var value, string output)
    signal failed(string message, int exitCode, string output)
    signal completed(int exitCode)

    function executable() {
        if (root.program.length > 0)
            return root.program;
        return root.helper.length > 0 ? root.helperRoot + "/" + root.helper : "";
    }

    function execute(argumentsValue, inputValue) {
        if (root.running)
            return false;
        const target = root.executable();
        if (target.length === 0) {
            root.failed(root.failureMessage, -1, "");
            root.completed(-1);
            return false;
        }
        const argumentsList = Array.isArray(argumentsValue) ? argumentsValue : [];
        root.stdoutText = "";
        root.stderrText = "";
        root.pendingInput = inputValue === undefined || inputValue === null
            ? "" : String(inputValue);
        commandProcess.exec([target].concat(argumentsList.map(function(value) {
            return String(value);
        })));
        return true;
    }

    function cleanedError() {
        let message = root.stderrText.trim();
        const prefix = root.errorPrefix.length > 0 ? root.errorPrefix : root.helper;
        if (prefix.length > 0 && message.indexOf(prefix + ":") === 0)
            message = message.slice(prefix.length + 1).trim();
        return message;
    }

    function finish(exitCode) {
        root.pendingInput = "";
        const output = root.trimOutput ? root.stdoutText.trim() : root.stdoutText;
        if (exitCode !== 0) {
            root.failed(root.cleanedError() || root.failureMessage, exitCode, output);
            root.finalizing = false;
            root.completed(exitCode);
            return;
        }
        if (!root.parseJson) {
            root.succeeded(output, output);
            root.finalizing = false;
            root.completed(exitCode);
            return;
        }
        try {
            const value = JSON.parse(output.length > 0 ? output : root.emptyJson);
            root.succeeded(value, output);
        } catch (exception) {
            root.failed(root.parseFailureMessage, exitCode, output);
        }
        root.finalizing = false;
        root.completed(exitCode);
    }

    Process {
        id: commandProcess
        stdinEnabled: root.stdinEnabled

        stdout: StdioCollector {
            onStreamFinished: root.stdoutText = text
        }
        stderr: StdioCollector {
            onStreamFinished: root.stderrText = text
        }
        onStarted: {
            if (root.stdinEnabled && root.pendingInput.length > 0) {
                write(root.pendingInput);
                root.pendingInput = "";
            }
        }
        onExited: function(exitCode) {
            root.finalizing = true;
            root.pendingExitCode = exitCode;
            Qt.callLater(function() { root.finish(root.pendingExitCode); });
        }
    }
}

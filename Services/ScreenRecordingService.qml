pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import QtCore

import Quickshell
import Quickshell.Io

Singleton {
    id: root

    readonly property bool available: StandardPaths.findExecutable("wf-recorder").toString() !== ""
    readonly property string directory: {
        const videos = StandardPaths.writableLocation(StandardPaths.MoviesLocation);
        return decodeURIComponent(videos.toString().replace(/^file:\/\//, ""))
                + "/Screen Recordings";
    }
    readonly property bool active: startDelay.running || prepareDirectory.running
                                   || audioSourceCheck.running || recorder.running
                                   || verifyRecording.running || stopping
    readonly property bool recording: !!recorder.processId
    readonly property string audioSource: "pipeweaver_audience_mix"
    readonly property string audioSourceLabel: "PipeWeaver Audience Mix"
    property bool audioEnabled: false
    property int frameRate: 30
    property bool stopping: false
    property string outputPath: ""

    function start(output, delay) {
        if (!available || active || !output)
            return;
        if (audioEnabled && !StandardPaths.findExecutable("pactl").toString()) {
            notify("Recording failed",
                   "Audio recording requires pactl to check the capture source.");
            return;
        }

        const stamp = Qt.formatDateTime(new Date(), "yyyy-MM-dd_HH-mm-ss-zzz");
        outputPath = directory + "/Recording-" + stamp + ".mp4";

        const command = ["wf-recorder", "--output", output, "--file", outputPath, "--framerate",
                         frameRate.toString(), "--codec", "libx264", "--pixel-format", "yuv420p",
                         "-p", "preset=veryfast"];
        if (audioEnabled)
            command.push("--audio-backend=pulse", "--audio=" + audioSource, "--audio-codec=aac");
        recorder.command = command;

        startDelay.interval = delay;
        startDelay.restart();
    }

    function stop() {
        if (!recording || stopping)
            return;

        stopping = true;
        // SIGINT lets wf-recorder write the MP4 trailer before it exits.
        recorder.signal(2);
    }

    function notify(title, body) {
        Quickshell.execDetached(["notify-send", "-a", "Lumen", title, body]);
    }

    Timer {
        id: startDelay

        onTriggered: {
            if (root.audioEnabled)
                audioSourceCheck.running = true;
            else
                prepareDirectory.running = true;
        }
    }

    Process {
        id: audioSourceCheck

        command: ["pactl", "get-source-mute", root.audioSource]

        // qmllint disable signal-handler-parameters
        onExited: exitCode => {
            if (exitCode === 0)
                prepareDirectory.running = true;
            else
                root.notify("Recording failed", root.audioSourceLabel + " audio is unavailable.");
        }
        // qmllint enable signal-handler-parameters
    }

    Process {
        id: prepareDirectory

        command: ["mkdir", "-p", "--", root.directory]

        // qmllint disable signal-handler-parameters
        onExited: exitCode => {
            if (exitCode === 0)
                recorder.running = true;
            else
                root.notify("Recording failed", "Could not create " + root.directory);
        }
        // qmllint enable signal-handler-parameters
    }

    Process {
        id: recorder

        property string capturedError: ""

        onStarted: capturedError = ""

        stderr: StdioCollector {
            onStreamFinished: recorder.capturedError = text.trim()
        }

        // qmllint disable signal-handler-parameters
        onExited: exitCode => {
            root.stopping = false;
            if (exitCode === 0) {
                verifyRecording.running = true;
            } else {
                if (capturedError)
                    console.warn("Screen recording:", capturedError);
                root.notify("Recording failed", "wf-recorder exited before saving the recording.");
            }
        }
        // qmllint enable signal-handler-parameters
    }

    Process {
        id: verifyRecording

        command: ["test", "-s", root.outputPath]

        // qmllint disable signal-handler-parameters
        onExited: exitCode => {
            if (exitCode === 0)
                root.notify("Recording saved", root.outputPath);
            else
                root.notify("Recording failed", "No video was written.");
        }
        // qmllint enable signal-handler-parameters
    }
}

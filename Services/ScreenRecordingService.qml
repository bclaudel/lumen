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
    readonly property bool pactlAvailable: StandardPaths.findExecutable("pactl").toString() !== ""
    readonly property bool loadingAudioSources: audioSourceQuery.running
    readonly property string audioSourceLabel: selectedAudioSource?.label ?? "Muted"
    property var audioSources: []
    property var selectedAudioSource: null
    property int frameRate: 30
    property bool stopping: false
    property string outputPath: ""

    function refreshAudioSources() {
        if (pactlAvailable)
            audioSourceQuery.running = true;
    }

    function updateAudioSources(text) {
        let sources;
        try {
            sources = JSON.parse(text);
        } catch (error) {
            audioSources = [];
            return;
        }

        const entries = sources.map(source => {
            const description = source.description || source.name;
            const label = description.replace(/^(Monitor of )?PipeWeaver /, "");
            return {
                name: source.name,
                label: label
            };
        });
        entries.sort((first, second) => {
            const firstPipeWeaver = first.name.startsWith("pipeweaver_");
            const secondPipeWeaver = second.name.startsWith("pipeweaver_");
            return Number(secondPipeWeaver) - Number(firstPipeWeaver) || first.label.localeCompare(
                        second.label);
        });
        audioSources = entries;
    }

    function start(output, delay) {
        if (!available || active || !output)
            return;
        const source = selectedAudioSource;
        if (source && !pactlAvailable) {
            notify("Recording failed",
                   "Audio recording requires pactl to check the capture source.");
            return;
        }

        const stamp = Qt.formatDateTime(new Date(), "yyyy-MM-dd_HH-mm-ss-zzz");
        outputPath = directory + "/Recording-" + stamp + ".mp4";

        const command = ["wf-recorder", "--output", output, "--file", outputPath, "--framerate",
                         frameRate.toString(), "--codec", "libx264", "--pixel-format", "yuv420p",
                         "-p", "preset=veryfast"];
        if (source)
            command.push("--audio-backend=pulse", "--audio=" + source.name, "--audio-codec=aac");
        recorder.command = command;
        audioSourceCheck.source = source;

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

    Process {
        id: audioSourceQuery

        command: ["pactl", "--format=json", "list", "sources"]

        stdout: StdioCollector {
            onStreamFinished: root.updateAudioSources(text)
        }
    }

    Timer {
        id: startDelay

        onTriggered: {
            if (audioSourceCheck.source)
                audioSourceCheck.running = true;
            else
                prepareDirectory.running = true;
        }
    }

    Process {
        id: audioSourceCheck

        property var source: null

        command: source ? ["pactl", "get-source-mute", source.name] : []

        // qmllint disable signal-handler-parameters
        onExited: exitCode => {
            if (exitCode === 0)
                prepareDirectory.running = true;
            else
                root.notify("Recording failed", source.label + " audio is unavailable.");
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

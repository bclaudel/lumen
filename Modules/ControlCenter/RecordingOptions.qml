pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import qs.Common
import qs.Services
import qs.Widgets

ControlCenterSurface {
    id: root

    property bool sourcePickerOpen: false
    readonly property int optionHeight: 32

    implicitHeight: options.implicitHeight + 2 * Theme.spacingS
    onVisibleChanged: {
        if (!visible)
            sourcePickerOpen = false;
    }

    GridLayout {
        id: options

        anchors.fill: parent
        anchors.margins: Theme.spacingS
        columns: 4
        columnSpacing: Theme.spacingS
        rowSpacing: Theme.spacingS

        StyledText {
            Layout.column: 0
            Layout.fillWidth: true
            Layout.row: 0
            color: Theme.surfaceTextMedium
            font.pixelSize: Theme.fontSizeSmall
            horizontalAlignment: Text.AlignHCenter
            text: "Audio"
        }

        Rectangle {
            Layout.bottomMargin: Theme.spacingXS
            Layout.column: 1
            Layout.fillHeight: true
            Layout.row: 0
            Layout.rowSpan: 2
            Layout.topMargin: Theme.spacingXS
            color: Theme.outlineStrong
            implicitWidth: 1
        }

        StyledText {
            Layout.column: 2
            Layout.columnSpan: 2
            Layout.fillWidth: true
            Layout.row: 0
            color: Theme.surfaceTextMedium
            font.pixelSize: Theme.fontSizeSmall
            horizontalAlignment: Text.AlignHCenter
            text: "Framerate"
        }

        RecordingOptionButton {
            id: sourceButton

            Layout.column: 0
            Layout.fillWidth: true
            Layout.preferredHeight: root.optionHeight
            Layout.preferredWidth: 136
            Layout.row: 1
            Accessible.name: "Audio source: " + text
            selected: root.sourcePickerOpen
            text: ScreenRecordingService.audioSourceLabel

            contentItem: RowLayout {
                spacing: Theme.spacingXS

                StyledText {
                    Layout.fillWidth: true
                    text: sourceButton.text
                    wrapMode: Text.NoWrap
                }

                MaterialIcon {
                    name: root.sourcePickerOpen ? "expand_less" : "expand_more"
                    size: Theme.iconSizeSmall
                }
            }

            onClicked: {
                root.sourcePickerOpen = !root.sourcePickerOpen;
                if (root.sourcePickerOpen)
                    ScreenRecordingService.refreshAudioSources();
            }
        }

        Repeater {
            model: [30, 60]

            delegate: RecordingOptionButton {
                required property int index
                required property int modelData

                Layout.column: index + 2
                Layout.fillWidth: true
                Layout.preferredHeight: root.optionHeight
                Layout.preferredWidth: 64
                Layout.row: 1
                Accessible.checked: selected
                Accessible.role: Accessible.RadioButton
                selected: ScreenRecordingService.frameRate === modelData
                text: modelData + " fps"

                onClicked: ScreenRecordingService.frameRate = modelData
            }
        }

        ListView {
            id: sourceList

            Layout.column: 0
            Layout.columnSpan: 4
            Layout.fillWidth: true
            Layout.preferredHeight: Math.min(140, count * root.optionHeight + Math.max(0, count - 1)
                                             * spacing)
            Layout.row: 2
            clip: true
            model: [
                {
                    name: "",
                    label: "Muted"
                }
            ].concat(ScreenRecordingService.audioSources)
            spacing: Theme.spacingXS
            visible: root.sourcePickerOpen

            ScrollBar.vertical: ScrollBar {
                id: sourceScrollBar

                minimumSize: height > 0 ? Math.min(1, 24 / height) : 1
                padding: 0
                policy: sourceList.contentHeight > sourceList.height ? ScrollBar.AlwaysOn :
                                                                       ScrollBar.AlwaysOff
                width: 3

                contentItem: Rectangle {
                    color: Theme.surfaceTextMedium
                    implicitHeight: 24
                    radius: width / 2
                }
            }

            delegate: RecordingOptionButton {
                id: sourceOption

                required property var modelData

                Accessible.checked: selected
                Accessible.role: Accessible.RadioButton
                height: root.optionHeight
                selected: modelData.name === (ScreenRecordingService.selectedAudioSource?.name
                                              ?? "")
                text: modelData.label
                width: sourceList.width - (sourceScrollBar.visible ? sourceScrollBar.width
                                                                     + Theme.spacingXS : 0)

                contentItem: StyledText {
                    text: sourceOption.text
                    wrapMode: Text.NoWrap
                }

                onClicked: {
                    ScreenRecordingService.selectedAudioSource = modelData.name ? modelData : null;
                    root.sourcePickerOpen = false;
                    sourceButton.forceActiveFocus();
                }
            }
        }

        StyledText {
            Layout.column: 0
            Layout.columnSpan: 4
            Layout.fillWidth: true
            Layout.row: 3
            color: Theme.surfaceTextMedium
            font.pixelSize: Theme.fontSizeSmall
            text: ScreenRecordingService.loadingAudioSources ? "Loading audio sources…" :
                                                               "Audio sources unavailable"
            visible: root.sourcePickerOpen && ScreenRecordingService.audioSources.length === 0
        }
    }
}

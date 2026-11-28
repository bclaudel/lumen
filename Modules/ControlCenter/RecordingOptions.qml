pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts

import qs.Common
import qs.Services
import qs.Widgets

ControlCenterSurface {
    implicitHeight: options.implicitHeight + 2 * Theme.spacingS

    GridLayout {
        id: options

        anchors.fill: parent
        anchors.margins: Theme.spacingS
        columns: 5
        columnSpacing: Theme.spacingS
        rowSpacing: Theme.spacingS

        StyledText {
            Layout.column: 0
            Layout.columnSpan: 2
            Layout.fillWidth: true
            Layout.row: 0
            color: Theme.surfaceTextMedium
            font.pixelSize: Theme.fontSizeSmall
            horizontalAlignment: Text.AlignHCenter
            text: "Audio"
        }

        Rectangle {
            Layout.bottomMargin: Theme.spacingXS
            Layout.column: 2
            Layout.fillHeight: true
            Layout.row: 0
            Layout.rowSpan: 2
            Layout.topMargin: Theme.spacingXS
            color: Theme.outlineStrong
            implicitWidth: 1
        }

        StyledText {
            Layout.column: 3
            Layout.columnSpan: 2
            Layout.fillWidth: true
            Layout.row: 0
            color: Theme.surfaceTextMedium
            font.pixelSize: Theme.fontSizeSmall
            horizontalAlignment: Text.AlignHCenter
            text: "Framerate"
        }

        Repeater {
            model: [
                {
                    audioEnabled: true,
                    column: 0
                },
                {
                    audioEnabled: false,
                    column: 1
                },
                {
                    frameRate: 30,
                    column: 3
                },
                {
                    frameRate: 60,
                    column: 4
                }
            ]

            delegate: Controls.AbstractButton {
                id: optionButton

                required property var modelData
                readonly property bool audioOption: typeof modelData.audioEnabled === "boolean"
                readonly property bool selected: audioOption ? ScreenRecordingService.audioEnabled
                                                               === modelData.audioEnabled :
                                                               ScreenRecordingService.frameRate
                                                               === modelData.frameRate

                Layout.column: modelData.column
                Layout.fillWidth: true
                Layout.preferredHeight: 32
                Layout.preferredWidth: 64
                Layout.row: 1
                Accessible.checked: selected
                Accessible.name: audioOption ? "Audio " + text : text
                Accessible.role: Accessible.RadioButton
                hoverEnabled: enabled
                leftPadding: Theme.spacingS
                rightPadding: Theme.spacingS
                text: audioOption ? (modelData.audioEnabled ? "On" : "Off") : modelData.frameRate
                                    + " fps"

                background: ControlCenterSurface {
                    border.color: optionButton.selected ? Theme.primary : Theme.outlineMedium
                    color: optionButton.selected ? Theme.primarySelected : "transparent"

                    StateOverlay {
                        hovered: optionButton.hovered
                        pressed: optionButton.down
                        focused: optionButton.visualFocus
                    }
                }

                contentItem: StyledText {
                    horizontalAlignment: Text.AlignHCenter
                    text: optionButton.text
                    wrapMode: Text.NoWrap
                }

                onClicked: {
                    if (audioOption)
                        ScreenRecordingService.audioEnabled = modelData.audioEnabled;
                    else
                        ScreenRecordingService.frameRate = modelData.frameRate;
                }
            }
        }
    }
}

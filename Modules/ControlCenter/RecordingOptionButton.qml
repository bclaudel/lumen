pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls as Controls

import qs.Common
import qs.Widgets

Controls.AbstractButton {
    id: root

    property bool selected: false

    hoverEnabled: enabled
    leftPadding: Theme.spacingS
    rightPadding: Theme.spacingS

    background: ControlCenterSurface {
        border.color: root.selected ? Theme.primary : Theme.outlineMedium
        color: root.selected ? Theme.primarySelected : "transparent"

        StateOverlay {
            hovered: root.hovered
            pressed: root.down
            focused: root.visualFocus
        }
    }

    contentItem: StyledText {
        horizontalAlignment: Text.AlignHCenter
        text: root.text
        wrapMode: Text.NoWrap
    }
}

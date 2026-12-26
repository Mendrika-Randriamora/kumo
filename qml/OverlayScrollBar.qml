import QtQuick
import QtQuick.Controls

ScrollBar {
    id: control

    // Thinnest possible scrollbar: visible 2 px pill at rest,
    // 4 px on hover, with a minimal 1 px margin on the edges.
    property real thinWidth: 4
    property real hoverWidth: 6

    implicitWidth: orientation === Qt.Vertical ? (hovered || pressed ? hoverWidth : thinWidth) : 0
    implicitHeight: orientation === Qt.Horizontal ? (hovered || pressed ? hoverWidth : thinWidth) : 0

    padding: 1

    // Smooth animation when widening on hover
    Behavior on implicitWidth { NumberAnimation { duration: 150; easing.type: Easing.OutQuad } }
    Behavior on implicitHeight { NumberAnimation { duration: 150; easing.type: Easing.OutQuad } }

    // The thumb (gray pill)
    contentItem: Rectangle {
        radius: width / 2
        color: control.pressed ? "#d1d1d6" : (control.hovered ? "#aeaeb2" : "#8e8e93")

        // Visible while scrolling or hovering, fades out at rest
        opacity: (control.active || control.hovered || control.pressed) ? 0.85 : 0.0
        Behavior on opacity { NumberAnimation { duration: 250 } }
    }

    // Completely invisible background (floating mode)
    background: Item {}
}

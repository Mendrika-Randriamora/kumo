import QtQuick
import QtQuick.Controls

ScrollBar {
    id: control

    // Épaisseur : s'élargit légèrement au survol comme sur les navigateurs modernes
    property real thinWidth: 6
    property real hoverWidth: 9

    implicitWidth: orientation === Qt.Vertical ? (hovered || pressed ? hoverWidth : thinWidth) : 0
    implicitHeight: orientation === Qt.Horizontal ? (hovered || pressed ? hoverWidth : thinWidth) : 0

    // Marge par rapport au bord de l'écran (comme sur la capture)
    padding: 2

    // Animation fluide lors de l'élargissement au survol
    Behavior on implicitWidth { NumberAnimation { duration: 150; easing.type: Easing.OutQuad } }
    Behavior on implicitHeight { NumberAnimation { duration: 150; easing.type: Easing.OutQuad } }

    // Le curseur (la pilule grise)
    contentItem: Rectangle {
        radius: width / 2
        color: control.pressed ? "#d1d1d6" : (control.hovered ? "#aeaeb2" : "#8e8e93")

        // Visible pendant le scroll ou le survol, s'estompe au repos
        opacity: (control.active || control.hovered || control.pressed) ? 0.85 : 0.0
        Behavior on opacity { NumberAnimation { duration: 250 } }
    }

    // Fond totalement invisible (mode flottant)
    background: Item {}
}

import QtQuick 2.0
import QtQuick.Layouts 1.0
import Menus 1.0

Item {
    id: root

    Theme {
        id: theme
    }

    // Propriétés
    property string text: ""
    property string shortcut: ""
    property bool chevron: false
    property string badge: ""
    property string badgeMax: ""
    property bool menuEnabled: true
    property bool header: false
    property bool active: false
    property bool checked: false

    signal clicked()

    implicitWidth: 220
    implicitHeight: theme.itemHeight

    // Fond (surbrillance / actif / désactivé)
    Rectangle {
        id: bg
        anchors.fill: parent
        radius: theme.itemRadius
        color: header ? "transparent"
            : (!menuEnabled ? "transparent"
            : (active || checked ? theme.hover : "transparent"))
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: theme.spacingH
        anchors.rightMargin: theme.spacingH
        spacing: theme.spacingH

        // Texte principal (mnémotechnique soulignée via <u>)
        Text {
            id: label
            text: root.text
            textFormat: Text.StyledText
            color: header ? theme.disabledText
                : (!menuEnabled ? theme.disabledText : theme.text)
            font.pixelSize: theme.fontSize
            enabled: root.menuEnabled
            Layout.fillWidth: true
            wrapMode: Text.NoWrap
        }

        // Badge compteur (pilule)
        Rectangle {
            visible: root.badge !== ""
            radius: theme.badgeRadius
            color: theme.badgeBg
            implicitWidth: 44
            implicitHeight: 20

            Text {
                anchors.centerIn: parent
                anchors.leftMargin: 8
                anchors.rightMargin: 8
                text: root.badgeMax !== "" ? root.badge + " / " + root.badgeMax : root.badge
                color: theme.badgeText
                font.pixelSize: theme.fontSizeSmall
            }
        }

        // Raccourci clavier
        Text {
            id: shortcutLabel
            text: root.shortcut
            color: theme.textDim
            font.pixelSize: theme.fontSizeSmall
            visible: root.shortcut !== ""
        }

        // Chevron de sous-menu
        Text {
            id: chevronLabel
            text: "›"
            color: theme.chevron
            font.pixelSize: theme.fontSize
            visible: root.chevron
        }
    }

    // Interaction souris
    MouseArea {
        id: mouse
        anchors.fill: parent
        enabled: root.menuEnabled && !root.header
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor

        onEntered: if (root.menuEnabled && !root.header) root.active = true
        onExited: root.active = false
        onClicked: {
            if (root.menuEnabled && !root.header) {
                root.clicked()
                mouse.pressed = false
            }
        }

        // Activation clavier (Entrée / Espace) lorsque l'élément a le focus
        Keys.onPressed: (event) => {
            if (root.menuEnabled && !root.header
                && (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space)) {
                root.clicked()
                event.accepted = true
            }
        }
    }

    FocusScope {
        focus: mouse.containsMouse
    }
}

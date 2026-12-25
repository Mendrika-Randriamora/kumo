import QtQuick 2.0
import QtQuick.Layouts 1.0
import Menus 1.0

ContextMenuPopup {
    id: root

    Theme {
        id: theme
    }

    // —— Propriétés ——
    property string tabId: ""
    property var workspaceList: []
    property int essentialsCount: 6
    property int essentialsMax: 12

    // —— Signaux typés ——
    signal moveTabToSpace(string space, string tabId)
    signal moveTabToPosition(string position, string tabId)

    contentItem: Column {
        id: col
        spacing: 0

        // ——— Section 1 : profil actif & espaces/groupes ———
        // En-tête (non cliquable)
        ContextMenuItem {
            text: "Default Profile"
            header: true
        }

        ContextMenuItem {
            text: "<u>E</u>ssentials"
            badge: String(root.essentialsCount)
            badgeMax: String(root.essentialsMax)
            onClicked: root.moveTabToSpace("Essentials", root.tabId)
        }
        ContextMenuItem {
            text: "Aucun autre workspace"
            visible: root.workspaceList.length === 0
            menuEnabled: false
        }
        Repeater {
            model: root.workspaceList
            ContextMenuItem {
                required property var modelData
                text: modelData.name
                chevron: true
                onClicked: root.moveTabToSpace(modelData.wsId, root.tabId)
            }
        }

        // Filet
        Rectangle {
            height: 1
            color: theme.separator
            Layout.fillWidth: true
            implicitHeight: 1
            Layout.topMargin: theme.spacingV
            Layout.bottomMargin: theme.spacingV
            Layout.leftMargin: theme.spacingH
            Layout.rightMargin: theme.spacingH
        }

        // ——— Section 2 : position / fenêtre ———
        ContextMenuItem {
            text: "Move to <u>S</u>tart"
            onClicked: root.moveTabToPosition("start", root.tabId)
        }
        ContextMenuItem {
            text: "Move to <u>E</u>nd"
            onClicked: root.moveTabToPosition("end", root.tabId)
        }
        ContextMenuItem {
            text: "Move to New <u>W</u>indow"
            onClicked: root.moveTabToPosition("newwindow", root.tabId)
        }
    }
}

import QtQuick 2.0
import QtQuick.Layouts 1.0
import Menus 1.0

ContextMenuPopup {
    id: root

    Theme {
        id: theme
    }

    // —— Propriétés ——
    property var tabData: null
    property var workspaceList: []
    property int essentialsCount: 6

    Component.onCompleted: {
        if (tabData === null) {
            tabData = { id: "", title: "", isPinned: false, kind: "normal", profileName: "", spaceName: "", pinnedUrl: "" }
        }
    }

    readonly property var effectiveTabData: tabData ? tabData : { id: "", title: "", isPinned: false, kind: "normal", profileName: "", spaceName: "", pinnedUrl: "" }
    readonly property string tabKind: {
        const d = effectiveTabData
        if (d.kind === "pinned" || d.kind === "essential") return d.kind
        return d.isPinned ? "pinned" : "normal"
    }

    // —— Signaux typés ——
    signal splitViewRequested(string tabId)
    signal changeLabelRequested(string tabId)
    signal pinTabRequested(string tabId)
    signal unpinTabRequested(string tabId)
    signal moveTabToEssentialsRequested(string tabId)
    signal removeFromEssentialsRequested(string tabId)
    signal duplicateTabRequested(string tabId)
    signal moveTabToSpace(string space, string tabId)
    signal moveTabToPosition(string position, string tabId)
    signal openInContainerRequested(string container, string tabId)
    signal closeTabRequested(string tabId)
    signal closeMultipleTabsRequested(string mode, string tabId)
    signal reopenClosedTabRequested()
    signal editPinnedUrlRequested(string tabId)
    signal resetPinnedTabRequested(string tabId)

    // État du sous-menu "Move Tab"
    property bool moveTabMenuOpen: false

    // Sous-menu Move Tab (cascade)
    MoveTabMenu {
        id: moveTabMenu
        tabId: root.effectiveTabData.id
        workspaceList: root.workspaceList
        essentialsCount: root.essentialsCount
        essentialsMax: 12
        onMoveTabToSpace: (space) => {
            if (space === "Essentials")
                root.moveTabToEssentialsRequested(root.effectiveTabData.id)
            else
                root.moveTabToSpace(space, root.effectiveTabData.id)
        }
        onMoveTabToPosition: root.moveTabToPosition(position, root.effectiveTabData.id)
    }

    contentItem: Column {
        id: col
        spacing: 0

        // ——— Section 1 : vue partagée & étiquetage ———
        ContextMenuItem {
            text: "Add <u>S</u>plit View..."
            onClicked: root.splitViewRequested(root.effectiveTabData.id)
        }
        ContextMenuItem {
            text: "Change Label..."
            onClicked: root.changeLabelRequested(root.effectiveTabData.id)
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

        // ——— Section 2 : gestion de l'onglet ———
        ContextMenuItem {
            text: "<u>P</u>in Tab"
            visible: root.tabKind === "normal"
            onClicked: root.pinTabRequested(root.effectiveTabData.id)
        }
        ContextMenuItem {
            text: "Un<u>p</u>in Tab"
            visible: root.tabKind === "pinned"
            onClicked: root.unpinTabRequested(root.effectiveTabData.id)
        }
        ContextMenuItem {
            text: "Move Tab to <u>E</u>ssentials"
            visible: root.tabKind !== "essential"
            onClicked: root.moveTabToEssentialsRequested(root.effectiveTabData.id)
        }
        ContextMenuItem {
            text: "<u>R</u>emove from Essentials"
            visible: root.tabKind === "essential"
            onClicked: root.removeFromEssentialsRequested(root.effectiveTabData.id)
        }
        ContextMenuItem {
            text: "<u>D</u>uplicate Tab"
            onClicked: root.duplicateTabRequested(root.effectiveTabData.id)
        }
        ContextMenuItem {
            id: moveTabItem
            text: "Mo<u>v</u>e Tab"
            chevron: true
            active: root.moveTabMenuOpen
            // Ouverture du sous-menu au survol (avec délai)
            MouseArea {
                id: moveMouse
                anchors.fill: parent
                hoverEnabled: true
                onEntered: moveTabHoverTimer.restart()
                onExited: moveTabHoverTimer.stop()
            }
            Timer {
                id: moveTabHoverTimer
                interval: 250
                repeat: false
                onTriggered: {
                    root.moveTabMenuOpen = true
                    // Ouvre le sous-menu à droite du menu parent,
                    // aligné sur l'entrée "Move Tab" (bascule à gauche si besoin)
                    moveTabMenu.openNextTo(moveTabItem, root)
                }
            }
            onClicked: {
                if (!root.moveTabMenuOpen) {
                    moveTabHoverTimer.trigger()
                }
            }
        }
        ContextMenuItem {
            text: "Op<u>e</u>n in New Container Tab"
            chevron: true
            onClicked: root.openInContainerRequested(root.effectiveTabData.profileName, root.effectiveTabData.id)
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

        // ——— Section 3 : fermeture & historique ———
        ContextMenuItem {
            text: "<u>C</u>lose Tab"
            shortcut: "Ctrl+W"
            onClicked: root.closeTabRequested(root.effectiveTabData.id)
        }
        ContextMenuItem {
            text: "Close <u>M</u>ultiple Tabs"
            chevron: true
            onClicked: root.closeMultipleTabsRequested("select", root.effectiveTabData.id)
        }
        ContextMenuItem {
            text: "Re<u>o</u>pen Closed Tab"
            onClicked: root.reopenClosedTabRequested()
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

        // ——— Section 4 : paramètres d'onglet épinglé ———
        ContextMenuItem {
            text: "Edit <u>P</u>inned URL"
            chevron: true
            menuEnabled: root.tabKind !== "normal"
            onClicked: root.editPinnedUrlRequested(root.effectiveTabData.id)
        }
        ContextMenuItem {
            text: "<u>R</u>eset Pinned Tab"
            menuEnabled: root.tabKind !== "normal"
            onClicked: root.resetPinnedTabRequested(root.effectiveTabData.id)
        }
    }

    // Gestion de la fermeture du sous-menu MoveTabMenu lorsque la souris le quitte
    // (délai léger pour permettre le passage entre les deux menus)
    Timer {
        id: moveTabCloseTimer
        interval: 150
        repeat: false
        onTriggered: root.moveTabMenuOpen = false
    }

    // Lorsque le sous-menu MoveTabMenu se ferme
    onMoveTabMenuOpenChanged: {
        if (!root.moveTabMenuOpen)
            moveTabCloseTimer.restart()
    }
}

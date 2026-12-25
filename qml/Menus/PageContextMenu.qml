import QtQuick 2.0
import QtQuick.Layouts 1.0
import Menus 1.0

ContextMenuPopup {
    id: root

    Theme {
        id: theme
    }

    // —— Signaux typés ——
    signal backRequested()
    signal forwardRequested()
    signal reloadRequested()
    signal bookmarkToggled(bool bookmarked)
    signal savePageRequested()
    signal selectAllRequested()
    signal screenshotRequested()
    signal inspectRequested()
    signal sendToMobileRequested(string device)

    property bool bookmarked: false

    contentItem: Column {
        id: col
        spacing: 0

        // ——— Section 1 : barre d'actions en tête ———
        Rectangle {
            color: theme.headerBg
            radius: theme.headerRadius
            implicitWidth: 200
            implicitHeight: theme.headerHeight

            RowLayout {
                anchors.fill: parent
                anchors.margins: 6
                spacing: 4

                // Précédent
                ContextMenuItem {
                    text: "<u>P</u>réécédent"
                    shortcut: "Alt+←"
                    onClicked: root.backRequested()
                }

                // Suivant
                ContextMenuItem {
                    text: "S<u>u</u>ivant"
                    shortcut: "Alt+→"
                    onClicked: root.forwardRequested()
                }

                // Actualiser
                ContextMenuItem {
                    text: "<u>A</u>ctualiser"
                    shortcut: "Ctrl+R"
                    onClicked: root.reloadRequested()
                }

                // Favori (toggle)
                ContextMenuItem {
                    text: "<u>F</u>avori"
                    checked: root.bookmarked
                    onClicked: root.bookmarkToggled(!root.bookmarked)
                }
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

        // ——— Section 2 : actions sur la page ———
        ContextMenuItem {
            text: "Save <u>P</u>age As..."
            shortcut: "Ctrl+S"
            onClicked: root.savePageRequested()
        }
        ContextMenuItem {
            text: "Select <u>A</u>ll"
            shortcut: "Ctrl+A"
            onClicked: root.selectAllRequested()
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

        // ——— Section 3 : capture ———
        ContextMenuItem {
            text: "<u>T</u>ake Screenshot"
            onClicked: root.screenshotRequested()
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

        // ——— Section 4 : développement ———
        ContextMenuItem {
            text: "Inspect (<u>Q</u>)"
            shortcut: "Q"
            onClicked: root.inspectRequested()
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

        // ——— Section 5 : partage ———
        ContextMenuItem {
            text: "Se<u>n</u>d to Mobile"
            chevron: true
            onClicked: root.sendToMobileRequested("")
        }
    }
}

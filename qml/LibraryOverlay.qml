import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

// Vue Bibliothèque : colonnes par workspace (Essentials, Épinglés, Onglets).
Item {
    id: overlay
    required property var browser
    anchors.fill: parent
    visible: browser.libraryOpen
    z: 1000

    function hostOf(u) {
        const m = /^[a-z][a-z0-9+.-]*:\/\/([^\/?#:]+)/i.exec(u || "")
        return m ? m[1] : ""
    }

    // Fond assombri : un clic en dehors du panneau ferme la vue.
    Rectangle {
        anchors.fill: parent
        color: Qt.rgba(0, 0, 0, 0.45)
        MouseArea {
            anchors.fill: parent
            onClicked: browser.libraryOpen = false
        }
    }

    Rectangle {
        id: panel
        anchors.centerIn: parent
        width: Math.min(parent.width - 64, Math.max(320, browser.workspaces.count * 276 + 32))
        height: parent.height - 64
        radius: 16
        color: browser.bg
        border.color: browser.hi
        border.width: 1

        // Bloque les clics et le défilement destinés à la page en dessous.
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
            onWheel: (wheel) => wheel.accepted = true
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 20
            spacing: 12

            RowLayout {
                Layout.fillWidth: true
                spacing: 10

                Text {
                    text: "Librairie"
                    color: browser.fg
                    font.pixelSize: 20
                    font.bold: true
                }
                Text {
                    text: browser.workspaces.count + (browser.workspaces.count > 1 ? " workspaces" : " workspace")
                    color: browser.dim
                    font.pixelSize: 13
                }
                Item { Layout.fillWidth: true }
                LibButton {
                    label: "+ Nouveau workspace"
                    onClicked: browser.addWorkspace()
                }
                LibButton {
                    label: "✕"
                    tip: "Fermer (Échap)"
                    implicitWidth: 30
                    onClicked: browser.libraryOpen = false
                }
            }

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 1
                color: browser.hi
            }

            Flickable {
                id: columnsFlick
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                contentWidth: cardsRow.width
                contentHeight: cardsRow.height
                boundsBehavior: Flickable.StopAtBounds
                ScrollBar.horizontal: OverlayScrollBar { policy: ScrollBar.AsNeeded }

                Row {
                    id: cardsRow
                    height: columnsFlick.height - 10
                    spacing: 16
                    Repeater {
                        model: browser.workspaces
                        WorkspaceCard {
                            height: cardsRow.height
                        }
                    }
                }
            }
        }
    }

    component LibButton: Rectangle {
        id: lb
        property string label: ""
        property string tip: ""
        signal clicked()
        implicitWidth: Math.max(28, labelText.implicitWidth + 18)
        implicitHeight: 28
        radius: 8
        color: lbMouse.containsMouse ? browser.hi : "transparent"

        Text {
            id: labelText
            anchors.centerIn: parent
            text: lb.label
            color: browser.fg
            font.pixelSize: 13
        }
        MouseArea {
            id: lbMouse
            anchors.fill: parent
            hoverEnabled: true
            onClicked: lb.clicked()
        }
        ToolTip.visible: lbMouse.containsMouse && lb.tip !== ""
        ToolTip.text: lb.tip
        ToolTip.delay: 400
    }

    component LibIcon: Item {
        id: ico
        property string url: ""
        property string title: ""
        implicitWidth: 18
        implicitHeight: 18
        readonly property string host: overlay.hostOf(url)

        Rectangle {
            anchors.fill: parent
            radius: 5
            color: browser.hi
            visible: img.status !== Image.Ready
            Text {
                anchors.centerIn: parent
                text: ico.title !== "" ? ico.title[0].toUpperCase() : "?"
                color: browser.fg
                font.pixelSize: 10
                font.bold: true
            }
        }
        Image {
            id: img
            anchors.fill: parent
            source: ico.host !== "" ? "https://icons.duckduckgo.com/ip3/" + ico.host + ".ico" : ""
            sourceSize: Qt.size(36, 36)
            fillMode: Image.PreserveAspectFit
            asynchronous: true
            smooth: true
        }
    }

    component LibTabRow: Rectangle {
        id: entry
        required property int index
        required property string workspaceId
        required property string kind
        required property string title
        required property string url
        property string cardWsId: ""
        property string wantKind: "normal"
        visible: workspaceId === cardWsId && (kind || "normal") === wantKind
        Layout.fillWidth: true
        implicitHeight: 30
        radius: 6
        color: entryMouse.containsMouse ? browser.hi : "transparent"

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 6
            anchors.rightMargin: 6
            spacing: 8

            LibIcon {
                url: entry.url
                title: entry.title
            }
            Text {
                Layout.fillWidth: true
                text: entry.title !== "" ? entry.title : entry.url
                color: browser.fg
                font.pixelSize: 12
                elide: Text.ElideRight
            }
        }
        MouseArea {
            id: entryMouse
            anchors.fill: parent
            hoverEnabled: true
            onClicked: {
                const t = browser.tabs.get(entry.index)
                if (t) browser.openWorkspaceTab(entry.workspaceId, t.id)
            }
        }
        ToolTip.visible: entryMouse.containsMouse && (entry.title !== "" || entry.url !== "")
        ToolTip.text: entry.url
        ToolTip.delay: 700
    }

    component SectionTitle: Text {
        Layout.leftMargin: 6
        Layout.topMargin: 6
        Layout.bottomMargin: 2
        color: browser.dim
        font.pixelSize: 11
        font.bold: true
    }

    component WorkspaceCard: Rectangle {
        id: card
        required property int index
        required property string wsId
        required property string name
        readonly property bool active: index === browser.currentWorkspace
        readonly property int essentials: { browser.tabRevision; return browser.countWorkspaceTabs(wsId, "essential") }
        readonly property int pinnedTabs: { browser.tabRevision; return browser.countWorkspaceTabs(wsId, "pinned") }
        readonly property int normalTabs: { browser.tabRevision; return browser.countWorkspaceTabs(wsId, "normal") }
        width: 260
        radius: 14
        color: browser.side
        border.width: active ? 2 : 1
        border.color: active ? browser.accent : browser.hi

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 12
            spacing: 8

            RowLayout {
                Layout.fillWidth: true
                spacing: 4

                TextField {
                    id: nameField
                    Layout.fillWidth: true
                    text: card.name
                    placeholderText: "Nom du workspace"
                    placeholderTextColor: browser.dim
                    color: browser.fg
                    font.pixelSize: 15
                    font.bold: true
                    selectByMouse: true
                    leftPadding: 6
                    rightPadding: 6
                    topPadding: 4
                    bottomPadding: 4
                    background: Rectangle {
                        color: nameField.activeFocus ? browser.pop : "transparent"
                        radius: 6
                        border.color: nameField.activeFocus ? browser.accent : "transparent"
                        border.width: 1
                    }
                    HoverHandler { id: nameHover }
                    ToolTip.visible: nameHover.hovered && !nameField.activeFocus
                    ToolTip.text: "Cliquer pour renommer"
                    ToolTip.delay: 500
                    onEditingFinished: {
                        const n = text.trim()
                        if (n === "") {
                            text = card.name
                        } else if (n !== card.name) {
                            browser.renameWorkspace(card.index, n)
                            text = n
                        }
                    }
                    Keys.onEscapePressed: (event) => {
                        text = card.name
                        focus = false
                        event.accepted = true
                    }
                }
                LibButton {
                    visible: browser.workspaces.count > 1
                    label: "✕"
                    tip: "Supprimer le workspace"
                    implicitWidth: 26
                    implicitHeight: 26
                    onClicked: browser.deleteWorkspace(card.index)
                }
            }

            Text {
                visible: card.active
                text: "Workspace actif"
                color: browser.accent
                font.pixelSize: 11
                Layout.leftMargin: 6
            }

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 1
                color: browser.hi
            }

            Flickable {
                id: cardFlick
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                contentWidth: width
                contentHeight: cardCol.implicitHeight
                boundsBehavior: Flickable.StopAtBounds
                ScrollBar.vertical: OverlayScrollBar { policy: ScrollBar.AsNeeded }

                ColumnLayout {
                    id: cardCol
                    width: cardFlick.width
                    spacing: 2

                    SectionTitle { visible: card.essentials > 0; text: "Essentials" }
                    Repeater {
                        model: browser.tabs
                        LibTabRow { cardWsId: card.wsId; wantKind: "essential" }
                    }

                    SectionTitle { visible: card.pinnedTabs > 0; text: "Épinglés" }
                    Repeater {
                        model: browser.tabs
                        LibTabRow { cardWsId: card.wsId; wantKind: "pinned" }
                    }

                    SectionTitle { visible: card.normalTabs > 0; text: "Onglets" }
                    Repeater {
                        model: browser.tabs
                        LibTabRow { cardWsId: card.wsId; wantKind: "normal" }
                    }

                    Text {
                        visible: card.essentials + card.pinnedTabs + card.normalTabs === 0
                        Layout.fillWidth: true
                        Layout.topMargin: 12
                        horizontalAlignment: Text.AlignHCenter
                        text: "Aucun onglet"
                        color: browser.dim
                        font.pixelSize: 12
                    }
                }
            }
        }
    }
}

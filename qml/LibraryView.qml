import QtQuick
import QtQuick.Controls
import QtQuick.Controls.impl
import QtQuick.Layouts
import "settings"

// Librairie (kumo://library) : vue plein écran hors workspace.
// Rail de navigation vertical à gauche, pages intégrées à droite.
Item {
    id: view
    property var browser: null
    property string activePage: "spaces"

    readonly property color fg: view.browser ? view.browser.fg : "#ffffff"
    readonly property color dim: view.browser ? view.browser.dim : "#a5a5aa"
    readonly property color side: view.browser ? view.browser.side : "#2e2e32"
    readonly property color pop: view.browser ? view.browser.pop : "#36363a"
    readonly property color hi: view.browser ? view.browser.hi : "#48484c"
    readonly property color accent: view.browser ? view.browser.accent : "#3584e4"

    property int dragWorkspaceFrom: -1
    property int dragWorkspaceTo: -1

    function showPage(page) {
        activePage = page
        if (page === "spaces")
            cardsFlick.contentX = 0
    }
    function showSpaces() {
        showPage("spaces")
    }
    function showHistory() {
        showPage("history")
    }
    function showDownloads() {
        showPage("downloads")
    }
    function showSettings() {
        showPage("settings")
    }
    function displayUrl(u) {
        const m = /^[a-z][a-z0-9+.-]*:\/\/([^\/?#:]+)/i.exec(u || "")
        const host = m ? m[1].replace(/^www\./i, "") : ""
        return host !== "" ? host : String(u || "")
    }
    function openHistoryUrl(url) {
        if (!view.browser || !url) return
        view.browser.libraryActive = false
        view.browser.newTab(url)
    }

    function beginWorkspaceDrag(from) {
        dragWorkspaceFrom = from
        dragWorkspaceTo = from
    }
    function updateWorkspaceDrag(to) {
        if (dragWorkspaceFrom >= 0)
            dragWorkspaceTo = to
    }
    function finishWorkspaceDrag() {
        if (dragWorkspaceFrom >= 0 && dragWorkspaceTo >= 0
                && dragWorkspaceFrom !== dragWorkspaceTo && view.browser)
            view.browser.moveWorkspace(dragWorkspaceFrom, dragWorkspaceTo)
        dragWorkspaceFrom = -1
        dragWorkspaceTo = -1
    }
    function cancelWorkspaceDrag() {
        dragWorkspaceFrom = -1
        dragWorkspaceTo = -1
    }
    /// Nombre d'onglets d'un workspace pour une catégorie (essential, pinned, normal).
    function tabCount(wsId, kind) {
        if (!view.browser) return 0
        const rev = view.browser.tabRevision
        let n = 0
        const tabs = view.browser.tabs
        for (let i = 0; i < tabs.count; i++) {
            const t = tabs.get(i)
            if (t.workspaceId === wsId && (t.kind || "normal") === kind) n++
        }
        return n
    }

    Rectangle {
        anchors.fill: parent
        color: view.side
    }

    // ── Rail de menu vertical à gauche ──
    Rectangle {
        id: rail
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        width: 128
        color: view.side

        // Zone de déplacement de la fenêtre sans bordure.
        Item {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            height: 44
            DragHandler { target: null; onActiveChanged: if (active && view.browser) view.browser.startSystemMove() }
        }

        ColumnLayout {
            id: railMenu
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.topMargin: 54
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 64
            spacing: 0

            Repeater {
                model: [
                    { page: "spaces", icon: "view-grid-symbolic", label: "Espaces" },
                    { page: "history", icon: "document-open-recent-symbolic", label: "Historique" },
                    { page: "downloads", icon: "folder-download-symbolic", label: "Téléchargements" },
                    { page: "settings", icon: "emblem-system-symbolic", label: "Paramètres" }
                ]
                Item {
                    required property var modelData
                    Layout.fillWidth: true
                    Layout.fillHeight: true

                    RailItem {
                        anchors.centerIn: parent
                        icon: modelData.icon
                        label: modelData.label
                        active: view.activePage === modelData.page
                        onClicked: view.showPage(modelData.page)
                    }
                }
            }
        }

        Row {
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 18
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 8

            RailButton {
                icon: "go-previous-symbolic"
                tip: "Retour au workspace précédent"
                onClicked: if (view.browser) view.browser.returnToWorkspace()
            }
            RailButton {
                icon: "list-add-symbolic"
                tip: "Nouveau workspace"
                onClicked: if (view.browser) view.browser.addWorkspace()
            }
        }
    }

    // ── Colonnes des workspaces (style Spaces) ──
    Flickable {
        id: cardsFlick
        visible: view.activePage === "spaces"
        anchors.left: rail.right
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.leftMargin: 18
        anchors.rightMargin: 28
        anchors.topMargin: 26
        anchors.bottomMargin: 26
        clip: true
        contentWidth: cardsRow.width
        contentHeight: height
        flickableDirection: Flickable.HorizontalFlick
        boundsBehavior: Flickable.StopAtBounds
        ScrollBar.horizontal: OverlayScrollBar { policy: ScrollBar.AsNeeded }

        Row {
            id: cardsRow
            height: cardsFlick.height
            spacing: 24
            Repeater {
                model: view.browser ? view.browser.workspaces : null
                WorkspaceCard {
                    height: cardsRow.height
                }
            }
        }
    }

    // ── Historique intégré à la Librairie ──
    HistoryPage {
        anchors.left: rail.right
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        visible: view.activePage === "history"
    }

    // ── Téléchargements intégrés à la Librairie ──
    DownloadsPage {
        anchors.left: rail.right
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        visible: view.activePage === "downloads"
    }

    // ── Paramètres intégrés à la Librairie ──
    SettingsPage {
        anchors.left: rail.right
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        visible: view.activePage === "settings"
        browser: view.browser
    }

    // ── Composants ──

    component RailItem: Rectangle {
        id: item
        property string icon: ""
        property string label: ""
        property bool active: false
        signal clicked()
        width: Math.max(92, labelText.implicitWidth + 20)
        height: 72
        radius: 12
        color: active
            ? view.hi
            : (railMouse.containsMouse ? Qt.rgba(view.fg.r, view.fg.g, view.fg.b, 0.08) : "transparent")

        ColumnLayout {
            anchors.centerIn: parent
            spacing: 6
            IconImage {
                Layout.alignment: Qt.AlignHCenter
                name: item.icon
                color: view.fg
                sourceSize: Qt.size(28, 28)
                width: 28; height: 28
            }
            Text {
                id: labelText
                Layout.alignment: Qt.AlignHCenter
                text: item.label
                color: view.fg
                font.pixelSize: 12
                font.bold: true
            }
        }
        MouseArea {
            id: railMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: item.clicked()
        }
    }

    component RailButton: Rectangle {
        id: btn
        property string icon: ""
        property string tip: ""
        signal clicked()
        width: 28; height: 28; radius: 8
        color: btnMouse.containsMouse ? view.hi : "transparent"

        IconImage {
            anchors.centerIn: parent
            name: btn.icon
            color: view.fg
            sourceSize: Qt.size(18, 18)
            width: 18; height: 18
        }
        MouseArea {
            id: btnMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: btn.clicked()
        }
        ToolTip.visible: btnMouse.containsMouse && btn.tip !== ""
        ToolTip.text: btn.tip
        ToolTip.delay: 400
    }

    component HistoryPage: Item {
        id: hp
        readonly property var history: view.browser ? view.browser.history : null
        readonly property int count: hp.history ? hp.history.count : 0

        ColumnLayout {
            anchors.fill: parent
            anchors.leftMargin: 32
            anchors.rightMargin: 32
            anchors.topMargin: 22
            anchors.bottomMargin: 26
            spacing: 16

            Text {
                text: "Historique"
                color: view.fg
                font.pixelSize: 24
                font.bold: true
            }
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 1
                color: view.hi
            }
            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true

                ListView {
                    id: historyList
                    anchors.fill: parent
                    visible: hp.count > 0
                    clip: true
                    spacing: 4
                    model: hp.history
                    boundsBehavior: Flickable.StopAtBounds
                    ScrollBar.vertical: OverlayScrollBar { policy: ScrollBar.AsNeeded }

                    delegate: Rectangle {
                        id: histRow
                        required property string title
                        required property string url
                        width: ListView.view.width
                        implicitHeight: 48
                        radius: 8
                        color: histMouse.containsMouse ? view.pop : "transparent"

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 8
                            anchors.rightMargin: 12
                            spacing: 10

                            WorkspaceIcon {
                                size: 18
                                url: histRow.url
                                title: histRow.title
                            }
                            Text {
                                Layout.fillWidth: true
                                text: histRow.title !== "" ? histRow.title : histRow.url
                                color: view.fg
                                font.pixelSize: 13
                                elide: Text.ElideRight
                            }
                            Text {
                                Layout.preferredWidth: Math.min(360, Math.round(historyList.width * 0.4))
                                text: view.displayUrl(histRow.url)
                                color: view.dim
                                font.pixelSize: 12
                                elide: Text.ElideRight
                                horizontalAlignment: Text.AlignRight
                            }
                        }
                        MouseArea {
                            id: histMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: view.openHistoryUrl(histRow.url)
                        }
                    }
                }
                Text {
                    anchors.centerIn: parent
                    visible: hp.count === 0
                    text: "Aucun historique"
                    color: view.dim
                    font.pixelSize: 13
                }
            }
        }
    }

    component DownloadsPage: Item {
        id: dp
        readonly property var downloads: view.browser ? view.browser.downloads : null
        readonly property int count: dp.downloads ? dp.downloads.count : 0

        ColumnLayout {
            anchors.fill: parent
            anchors.leftMargin: 32
            anchors.rightMargin: 32
            anchors.topMargin: 22
            anchors.bottomMargin: 26
            spacing: 16

            Text {
                text: "Téléchargements"
                color: view.fg
                font.pixelSize: 24
                font.bold: true
            }
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 1
                color: view.hi
            }
            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true

                ListView {
                    id: downloadsList
                    anchors.fill: parent
                    visible: dp.count > 0
                    clip: true
                    spacing: 4
                    model: dp.downloads
                    boundsBehavior: Flickable.StopAtBounds
                    ScrollBar.vertical: OverlayScrollBar { policy: ScrollBar.AsNeeded }

                    delegate: Rectangle {
                        id: dlRow
                        required property string key
                        required property string name
                        required property string url
                        required property string directory
                        required property real received
                        required property real total
                        required property bool finished
                        required property bool failed
                        readonly property string statusText: {
                            if (dlRow.failed) return "Échoué"
                            if (dlRow.finished) return "Terminé"
                            if (Number(dlRow.total) > 0)
                                return Math.min(100, Math.round(Number(dlRow.received) * 100 / Number(dlRow.total))) + " %"
                            return "En cours…"
                        }
                        width: ListView.view.width
                        implicitHeight: 54
                        radius: 8
                        color: "transparent"

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 8
                            anchors.rightMargin: 12
                            spacing: 10

                            IconImage {
                                name: "folder-download-symbolic"
                                color: view.fg
                                sourceSize: Qt.size(20, 20)
                                width: 20; height: 20
                            }
                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 2
                                Text {
                                    Layout.fillWidth: true
                                    text: dlRow.name !== "" ? dlRow.name : dlRow.url
                                    color: view.fg
                                    font.pixelSize: 13
                                    elide: Text.ElideRight
                                }
                                Text {
                                    Layout.fillWidth: true
                                    text: dlRow.directory !== "" ? dlRow.directory : view.displayUrl(dlRow.url)
                                    color: view.dim
                                    font.pixelSize: 11
                                    elide: Text.ElideMiddle
                                }
                            }
                            Text {
                                text: dlRow.statusText
                                color: dlRow.failed ? "#e01b24" : view.dim
                                font.pixelSize: 12
                            }
                        }
                    }
                }
                Text {
                    anchors.centerIn: parent
                    visible: dp.count === 0
                    text: "Aucun téléchargement"
                    color: view.dim
                    font.pixelSize: 13
                }
            }
        }
    }

    component MenuButton: Rectangle {
        id: menuBtn
        property string label: ""
        property string shortcut: ""
        signal clicked()
        implicitWidth: 220; implicitHeight: 32; radius: 7
        color: mbMouse.containsMouse ? view.hi : "transparent"

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 10
            anchors.rightMargin: 10
            spacing: 8
            Text {
                Layout.fillWidth: true
                text: menuBtn.label
                color: view.fg
                font.pixelSize: 13
                elide: Text.ElideRight
            }
            Text {
                text: menuBtn.shortcut
                color: view.dim
                font.pixelSize: 11
            }
        }
        MouseArea {
            id: mbMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: menuBtn.clicked()
        }
    }

    component WorkspaceIcon: Item {
        id: ico
        property string url: ""
        property string title: ""
        property int size: 18
        property bool audible: false
        implicitWidth: size
        implicitHeight: size
        readonly property string host: {
            const m = /^[a-z][a-z0-9+.-]*:\/\/([^\/?#:]+)/i.exec(ico.url || "")
            return m ? m[1] : ""
        }

        // Onglet sans URL : icône dossier comme dans la vue Espaces.
        IconImage {
            anchors.centerIn: parent
            visible: ico.host === ""
            name: "folder-symbolic"
            color: view.fg
            sourceSize: Qt.size(ico.size, ico.size)
            width: ico.size; height: ico.size
        }
        Rectangle {
            anchors.fill: parent
            visible: ico.host !== "" && img.status !== Image.Ready
            radius: Math.round(ico.size * 0.22)
            color: view.hi
            Text {
                anchors.centerIn: parent
                text: ico.title !== "" ? ico.title[0].toUpperCase() : "?"
                color: view.fg
                font.pixelSize: Math.max(8, Math.round(ico.size * 0.55))
                font.bold: true
            }
        }
        Image {
            id: img
            anchors.fill: parent
            visible: ico.host !== ""
            source: ico.host !== "" ? "https://icons.duckduckgo.com/ip3/" + ico.host + ".ico" : ""
            sourceSize: Qt.size(ico.size * 2, ico.size * 2)
            fillMode: Image.PreserveAspectFit
            smooth: true
            asynchronous: true
        }

        // Badge sonore : petit haut-parleur en haut à droite de l’icône.
        Rectangle {
            visible: ico.audible
            z: 2
            width: Math.max(11, Math.round(ico.size * 0.62))
            height: width
            radius: width / 2
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.rightMargin: -Math.round(width * 0.3)
            anchors.topMargin: -Math.round(height * 0.3)
            color: view.side
            IconImage {
                anchors.centerIn: parent
                name: "audio-volume-high-symbolic"
                color: view.fg
                sourceSize: Qt.size(Math.round(parent.width * 0.66),
                                    Math.round(parent.height * 0.66))
                width: sourceSize.width; height: sourceSize.height
            }
        }
    }

    // Tuile compacte pour un onglet Essentials (icône seule), comme dans la sidebar.
    component EssentialTile: Rectangle {
        id: tile
        required property int index
        required property string workspaceId
        required property string kind
        required property string title
        required property string url
        required property string icon
        required property bool audible
        property string cardWsId: ""
        readonly property string tabKind: kind || "normal"
        visible: tile.tabKind === "essential" && tile.workspaceId === tile.cardWsId
        implicitWidth: 74
        implicitHeight: 46
        radius: 10
        color: tileMouse.containsMouse ? view.hi : view.pop

        WorkspaceIcon {
            anchors.centerIn: parent
            size: 22
            url: tile.url
            title: tile.title
            audible: tile.audible
        }
        MouseArea {
            id: tileMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                if (!view.browser) return
                const t = view.browser.tabs.get(tile.index)
                if (t) view.browser.openWorkspaceTab(tile.workspaceId, t.id)
            }
        }
        ToolTip.visible: tileMouse.containsMouse
        ToolTip.text: tile.title
        ToolTip.delay: 400
    }

    component TabEntry: Rectangle {
        id: entry
        required property int index
        required property string workspaceId
        required property string kind
        required property string title
        required property string url
        required property string icon
        required property bool audible
        property string cardWsId: ""
        property string wantedKind: "normal"
        readonly property string tabKind: kind || "normal"
        visible: entry.workspaceId === entry.cardWsId && entry.tabKind === entry.wantedKind
        Layout.fillWidth: true
        implicitHeight: 34
        radius: 7
        color: entryMouse.containsMouse
            ? (view.browser && view.browser.dark ? Qt.rgba(1, 1, 1, 0.12) : Qt.rgba(0, 0, 0, 0.08))
            : "transparent"

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 8
            anchors.rightMargin: 8
            spacing: 10

            WorkspaceIcon {
                size: 18
                url: entry.url
                title: entry.title
                audible: entry.audible
            }
            Text {
                Layout.fillWidth: true
                text: entry.title !== "" ? entry.title : (entry.url !== "" ? entry.url : "Nouvel onglet")
                color: view.fg
                font.pixelSize: 13
                elide: Text.ElideRight
            }
        }
        MouseArea {
            id: entryMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                if (!view.browser) return
                const t = view.browser.tabs.get(entry.index)
                if (t) view.browser.openWorkspaceTab(entry.workspaceId, t.id)
            }
        }
        ToolTip.visible: entryMouse.containsMouse && entry.url !== ""
        ToolTip.text: entry.url
        ToolTip.delay: 700
    }

    component WorkspaceCard: Rectangle {
        id: card
        required property int index
        required property string wsId
        required property string name
        required property string sidebarColor
        property bool editing: false
        readonly property bool active: view.browser && index === view.browser.currentWorkspace
        readonly property bool dragSource: view.dragWorkspaceFrom === index
        readonly property bool dropTarget: view.dragWorkspaceFrom >= 0
            && view.dragWorkspaceTo === index && view.dragWorkspaceFrom !== index

        width: 256
        radius: 16
        color: view.browser ? view.browser.workspaceColorFor(sidebarColor) : view.side
        border.width: card.dropTarget ? 2 : 1
        border.color: card.dropTarget ? view.accent : view.hi
        opacity: card.dragSource ? 0.72 : 1
        Behavior on color { ColorAnimation { duration: 150 } }
        Behavior on opacity { NumberAnimation { duration: 100 } }

        // Double-clic sur la carte : ouvre le workspace.
        MouseArea {
            id: cardOpenMouse
            anchors.fill: parent
            acceptedButtons: Qt.LeftButton
            cursorShape: Qt.PointingHandCursor
            onDoubleClicked: card.open()
        }

        function open() {
            if (view.browser)
                view.browser.openWorkspace(card.index)
        }
        function startRename() {
            editing = true
            nameField.text = name
            nameField.forceActiveFocus()
            nameField.selectAll()
        }
        function commitRename() {
            if (!view.browser) {
                editing = false
                return
            }
            const n = nameField.text.trim()
            if (n === "") {
                nameField.text = card.name
            } else if (n !== card.name) {
                view.browser.renameWorkspace(card.index, n)
            }
            editing = false
            nameField.focus = false
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 16
            spacing: 10

            RowLayout {
                Layout.fillWidth: true
                spacing: 4

                Text {
                    visible: !card.editing
                    Layout.fillWidth: true
                    text: card.name
                    color: view.fg
                    font.pixelSize: 14
                    font.bold: true
                    elide: Text.ElideRight
                }
                TextField {
                    id: nameField
                    visible: card.editing
                    Layout.fillWidth: true
                    color: view.fg
                    font.pixelSize: 14
                    font.bold: true
                    selectByMouse: true
                    leftPadding: 4
                    rightPadding: 4
                    topPadding: 2
                    bottomPadding: 2
                    background: Rectangle {
                        color: view.pop
                        radius: 6
                        border.color: view.hi
                        border.width: 1
                    }
                    onEditingFinished: card.commitRename()
                    Keys.onEscapePressed: (event) => {
                        nameField.text = card.name
                        card.editing = false
                        nameField.focus = false
                        event.accepted = true
                    }
                }

                // Crayon d'édition du nom, comme dans la vue Espaces.
                Rectangle {
                    Layout.preferredWidth: 26
                    Layout.preferredHeight: 26
                    radius: 6
                    color: editMouse.containsMouse || card.editing
                        ? Qt.rgba(view.fg.r, view.fg.g, view.fg.b, 0.12)
                        : "transparent"
                    IconImage {
                        anchors.centerIn: parent
                        name: "edit-symbolic"
                        color: view.fg
                        sourceSize: Qt.size(15, 15)
                        width: 15; height: 15
                    }
                    MouseArea {
                        id: editMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: card.startRename()
                    }
                    ToolTip.visible: editMouse.containsMouse && !card.editing
                    ToolTip.text: "Renommer le workspace"
                    ToolTip.delay: 500
                }
            }

            Flickable {
                id: tabsFlick
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                contentWidth: width
                contentHeight: tabsCol.implicitHeight
                boundsBehavior: Flickable.StopAtBounds
                flickableDirection: Flickable.VerticalFlick
                ScrollBar.vertical: OverlayScrollBar { policy: ScrollBar.AsNeeded }

                // Double-clic sur le fond de la liste : ouvre le workspace.
                MouseArea {
                    width: tabsFlick.width
                    height: tabsFlick.height
                    y: tabsFlick.contentY
                    acceptedButtons: Qt.LeftButton
                    onDoubleClicked: card.open()
                }

                ColumnLayout {
                    id: tabsCol
                    width: tabsFlick.width
                    spacing: 8

                    // Onglets Essentials : grille compacte d'icônes.
                    GridLayout {
                        visible: view.tabCount(card.wsId, "essential") > 0
                        Layout.fillWidth: true
                        columns: 3
                        rowSpacing: 6
                        columnSpacing: 6
                        Repeater {
                            model: view.browser ? view.browser.tabs : null
                            EssentialTile {
                                cardWsId: card.wsId
                                Layout.fillWidth: true
                                Layout.preferredHeight: 46
                            }
                        }
                    }

                    // Onglets épinglés du workspace.
                    ColumnLayout {
                        visible: view.tabCount(card.wsId, "pinned") > 0
                        Layout.fillWidth: true
                        spacing: 2

                        Rectangle {
                            visible: view.tabCount(card.wsId, "essential") > 0
                            Layout.fillWidth: true
                            implicitHeight: 1
                            color: view.hi
                            Layout.topMargin: 2
                            Layout.bottomMargin: 2
                            Layout.leftMargin: 4
                            Layout.rightMargin: 4
                        }
                        Repeater {
                            model: view.browser ? view.browser.tabs : null
                            TabEntry {
                                cardWsId: card.wsId
                                wantedKind: "pinned"
                            }
                        }
                    }

                    // Onglets standards du workspace, séparés des épinglés.
                    ColumnLayout {
                        visible: view.tabCount(card.wsId, "normal") > 0
                        Layout.fillWidth: true
                        spacing: 2

                        Rectangle {
                            visible: view.tabCount(card.wsId, "essential") > 0
                                || view.tabCount(card.wsId, "pinned") > 0
                            Layout.fillWidth: true
                            implicitHeight: 1
                            color: view.hi
                            Layout.topMargin: 2
                            Layout.bottomMargin: 2
                            Layout.leftMargin: 4
                            Layout.rightMargin: 4
                        }
                        Repeater {
                            model: view.browser ? view.browser.tabs : null
                            TabEntry {
                                cardWsId: card.wsId
                                wantedKind: "normal"
                            }
                        }
                    }

                    Text {
                        visible: view.tabCount(card.wsId, "essential")
                            + view.tabCount(card.wsId, "pinned")
                            + view.tabCount(card.wsId, "normal") === 0
                        Layout.fillWidth: true
                        Layout.topMargin: 12
                        horizontalAlignment: Text.AlignHCenter
                        text: "Aucun onglet"
                        color: view.dim
                        font.pixelSize: 12
                    }
                }
            }

            // Pied de carte : poignée décorative à gauche, actions à droite.
            RowLayout {
                Layout.fillWidth: true
                spacing: 4

                Rectangle {
                    id: grip
                    Layout.preferredWidth: 26
                    Layout.preferredHeight: 26
                    radius: 6
                    color: gripMouse.containsMouse || gripMouse.dragging
                        ? Qt.rgba(view.fg.r, view.fg.g, view.fg.b, 0.12)
                        : "transparent"

                    Text {
                        anchors.centerIn: parent
                        text: "✥"
                        color: view.dim
                        font.pixelSize: 16
                        opacity: gripMouse.dragging ? 1 : 0.8
                    }
                    MouseArea {
                        id: gripMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        preventStealing: true
                        property real startX: 0
                        property int sourceIndex: -1
                        property bool dragging: false
                        cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor

                        onPressed: (mouse) => {
                            const p = gripMouse.mapToItem(cardsRow, mouse.x, mouse.y)
                            startX = p.x
                            sourceIndex = card.index
                            dragging = false
                        }
                        onPositionChanged: (mouse) => {
                            if (!pressed || !view.browser) return
                            const p = gripMouse.mapToItem(cardsRow, mouse.x, mouse.y)
                            const dx = p.x - startX
                            if (!dragging) {
                                if (Math.abs(dx) < 6) return
                                dragging = true
                                view.beginWorkspaceDrag(sourceIndex)
                            }
                            const step = card.width + cardsRow.spacing
                            const maxIndex = view.browser.workspaces.count - 1
                            let target = Math.round((card.x + dx) / step)
                            target = Math.max(0, Math.min(maxIndex, target))
                            view.updateWorkspaceDrag(target)
                        }
                        function finish(cancelled) {
                            if (dragging) {
                                if (cancelled) view.cancelWorkspaceDrag()
                                else view.finishWorkspaceDrag()
                            }
                            dragging = false
                            sourceIndex = -1
                        }
                        onReleased: finish(false)
                        onCanceled: finish(true)
                    }
                    ToolTip.visible: gripMouse.containsMouse && !gripMouse.dragging
                    ToolTip.text: "Glisser pour réorganiser les workspaces"
                    ToolTip.delay: 500
                }
                Item { Layout.fillWidth: true }

                Rectangle {
                    Layout.preferredWidth: 26
                    Layout.preferredHeight: 26
                    radius: 6
                    color: moreMouse.containsMouse
                        ? Qt.rgba(view.fg.r, view.fg.g, view.fg.b, 0.12)
                        : "transparent"
                    IconImage {
                        anchors.centerIn: parent
                        name: "view-more-symbolic"
                        color: view.fg
                        sourceSize: Qt.size(16, 16)
                        width: 16; height: 16
                    }
                    MouseArea {
                        id: moreMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: cardMenu.opened ? cardMenu.close() : cardMenu.open()
                    }
                    ToolTip.visible: moreMouse.containsMouse && !cardMenu.opened
                    ToolTip.text: "Actions du workspace"
                    ToolTip.delay: 500
                }
            }
        }

        Popup {
            id: cardMenu
            parent: card
            width: 190; padding: 6
            x: card.width - width - 12
            y: card.height - height - 46
            modal: false
            closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside
            background: Rectangle {
                color: view.pop
                border.color: view.hi
                radius: 10
            }
            contentItem: Column {
                width: 178
                spacing: 2
                MenuButton {
                    label: "Renommer"
                    onClicked: {
                        cardMenu.close()
                        card.startRename()
                    }
                }
                MenuButton {
                    label: "Supprimer le workspace"
                    onClicked: {
                        cardMenu.close()
                        if (view.browser) view.browser.deleteWorkspace(card.index)
                    }
                }
            }
        }
    }
}

import QtQuick
import QtQuick.Controls
import QtQuick.Controls.impl
import QtQuick.Layouts

Rectangle {
    id: bar
    required property var browser
    readonly property alias pointer: hover.hovered
    signal newTabRequested()
    signal libraryRequested()
    property string currentUrl: ""
    property real swipeAccum: 0
    property bool swipeCooldownActive: false
    width: 256
    color: browser.activeSidebarColor
    HoverHandler { id: hover; onHoveredChanged: bar.pointerChanged() }

    // Blocks clicks to the page and handles workspace switching
    // with the trackpad (two-finger horizontal swipe).
    MouseArea {
        anchors.fill: parent
        onWheel: (wheel) => {
            const dx = wheel.pixelDelta.x !== 0 ? wheel.pixelDelta.x : wheel.angleDelta.x
            const dy = wheel.pixelDelta.y !== 0 ? wheel.pixelDelta.y : wheel.angleDelta.y
            if (bar.handleSwipeDelta(dx, dy))
                wheel.accepted = true
        }
    }
    Timer { id: swipeIdle; interval: 180; onTriggered: bar.swipeAccum = 0 }
    Timer { id: swipeCooldown; interval: 320; onTriggered: bar.swipeCooldownActive = false }

    function hostOf(u) {
        const m = /^[a-z][a-z0-9+.-]*:\/\/([^\/?#:]+)/i.exec(u || "")
        return m ? m[1] : ""
    }
    function faviconUrl(u) {
        const host = hostOf(u)
        return host ? "https://icons.duckduckgo.com/ip3/" + host + ".ico" : ""
    }
    function domainOf(u) {
        const host = hostOf(u)
        return host ? host.replace(/^www\./i, "") : ""
    }
    function displayUrl(u) {
        const d = /^https?:\/\//i.test(u || "") ? domainOf(u) : ""
        return d !== "" ? d : (u || "")
    }
    function openTabMenu(tab, sceneX, sceneY) {
        if (!tab) return
        const kind = tab.kind || "normal"
        bar.browser.openTabContextMenu({
            id: tab.id,
            title: tab.title,
            kind: kind,
            isPinned: kind !== "normal",
            profileName: "Default",
            spaceName: bar.browser.workspaceName(tab.workspaceId),
            workspaceId: tab.workspaceId,
            pinnedUrl: tab.pinnedUrl || tab.url,
            folderId: tab.folderId || ""
        }, sceneX, sceneY)
    }
    function handleSwipeDelta(dx, dy) {
        if (bar.swipeCooldownActive) return false
        if (dx === 0 || Math.abs(dx) <= Math.abs(dy) * 1.5) return false
        bar.swipeAccum += dx
        swipeIdle.restart()
        if (Math.abs(bar.swipeAccum) >= 80) {
            const dir = bar.swipeAccum < 0 ? 1 : -1
            bar.swipeAccum = 0
            bar.swipeCooldownActive = true
            swipeCooldown.restart()
            bar.browser.switchWorkspace(bar.browser.currentWorkspace + dir)
        }
        return true
    }
    function copyText(t) {
        if (t === "") return
        clipboardHelper.text = t
        clipboardHelper.selectAll()
        clipboardHelper.copy()
    }
    TextEdit { id: clipboardHelper; visible: false }
    function syncAddress() {
        bar.currentUrl = bar.browser.view ? bar.browser.view.url.toString() : ""
        if (!address.activeFocus)
            address.text = bar.displayUrl(bar.currentUrl)
    }
    Connections { target: bar.browser; function onViewChanged() { bar.syncAddress() } }
    Connections { target: bar.browser.view; function onUrlChanged() { bar.syncAddress() } }
    Connections {
        target: bar.browser
        function onCurrentChanged() { if (tabSearch.opened) tabSearch.closeSearch() }
        function onActiveWorkspaceIdChanged() { if (tabSearch.opened) tabSearch.closeSearch() }
    }
    Component.onCompleted: syncAddress()

    component Btn: Rectangle {
        id: btn
        property string label: ""
        property string icon: ""
        property string tip: ""
        property bool active: false
        readonly property bool hovered: m.containsMouse
        signal clicked()
        implicitWidth: 30; implicitHeight: 30; radius: 8
        color: m.containsMouse || active ? bar.browser.hi : "transparent"
        Text {
            visible: btn.icon === ""
            anchors.centerIn: parent
            text: btn.label
            color: bar.browser.fg
            font.pixelSize: active ? 16 : 15
        }
        IconImage {
            visible: btn.icon !== ""
            anchors.centerIn: parent
            name: btn.icon
            color: bar.browser.fg
            sourceSize: Qt.size(16, 16)
            width: 16; height: 16
        }
        MouseArea {
            id: m
            anchors.fill: parent
            hoverEnabled: true
            onClicked: btn.clicked()
        }
        ToolTip.visible: m.containsMouse && tip !== ""
        ToolTip.text: tip
        ToolTip.delay: 400
    }

    component MediaButton: Rectangle {
        id: mbtn
        property string icon: ""
        property string tip: ""
        signal clicked()
        implicitWidth: 28; implicitHeight: 26; radius: 8
        color: mm.containsMouse ? bar.browser.hi : "transparent"

        IconImage {
            anchors.centerIn: parent
            name: mbtn.icon
            color: bar.browser.fg
            sourceSize: Qt.size(15, 15)
            width: 15; height: 15
        }
        MouseArea {
            id: mm
            anchors.fill: parent
            hoverEnabled: true
            onClicked: mbtn.clicked()
        }
        ToolTip.visible: mm.containsMouse && mbtn.tip !== ""
        ToolTip.text: mbtn.tip
        ToolTip.delay: 400
    }

    component Favicon: Item {
        id: fv
        property string url: ""
        property string src: ""
        property string title: ""
        property color fallbackColor: "#888888"
        property int size: 20
        property bool audible: false
        implicitWidth: size; implicitHeight: size
        readonly property string host: bar.hostOf(url)
        readonly property string primary: src !== "" ? src : bar.faviconUrl(url)
        readonly property string secondary: host !== "" ? "https://www.google.com/s2/favicons?domain=" + host + "&sz=64" : ""
        property bool triedSecondary: false
        onUrlChanged: triedSecondary = false
        onSrcChanged: triedSecondary = false

        Rectangle {
            anchors.fill: parent
            radius: Math.round(fv.size * 0.22)
            color: fv.fallbackColor
            visible: img.status !== Image.Ready
            Text {
                anchors.centerIn: parent
                text: fv.title !== "" ? fv.title[0] : "?"
                color: "white"; font.bold: true
                font.pixelSize: Math.max(8, Math.round(fv.size * 0.55))
            }
        }
        Image {
            id: img
            anchors.fill: parent
            source: fv.triedSecondary ? fv.secondary : fv.primary
            sourceSize: Qt.size(fv.size * 2, fv.size * 2)
            fillMode: Image.PreserveAspectFit
            smooth: true; asynchronous: true; cache: true
            onStatusChanged: {
                if (status === Image.Error && !fv.triedSecondary && fv.secondary !== "" && fv.primary !== fv.secondary)
                    fv.triedSecondary = true
            }
        }

        // Audio badge: small speaker at top right of the icon.
        Rectangle {
            visible: fv.audible
            z: 2
            width: Math.max(11, Math.round(fv.size * 0.62))
            height: width
            radius: width / 2
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.rightMargin: -Math.round(width * 0.3)
            anchors.topMargin: -Math.round(height * 0.3)
            color: bar.browser.activeSidebarColor
            IconImage {
                anchors.centerIn: parent
                name: "audio-volume-high-symbolic"
                color: bar.browser.fg
                sourceSize: Qt.size(Math.round(parent.width * 0.66),
                                    Math.round(parent.height * 0.66))
                width: sourceSize.width; height: sourceSize.height
            }
        }
    }

    component MenuRow: Rectangle {
        id: mr
        property string label
        property string shortcut: ""
        property string iconUrl: ""
        property string iconSrc: ""
        property color iconColor: "#888888"
        signal clicked()
        implicitWidth: 220; implicitHeight: 32; radius: 7
        color: enabled && mouse.containsMouse ? bar.browser.hi : "transparent"
        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 10; anchors.rightMargin: 10
            spacing: 8
            Favicon {
                visible: mr.iconUrl !== "" || mr.iconSrc !== ""
                size: 16
                url: mr.iconUrl
                src: mr.iconSrc
                title: mr.label
                fallbackColor: mr.iconColor
            }
            Text {
                Layout.fillWidth: true
                text: mr.label
                color: mr.enabled ? bar.browser.fg : bar.browser.dim
                font.pixelSize: 13
                elide: Text.ElideRight
            }
            Text {
                text: mr.shortcut
                color: bar.browser.dim
                font.pixelSize: 11
            }
        }
        MouseArea {
            id: mouse
            anchors.fill: parent
            enabled: mr.enabled
            hoverEnabled: true
            onClicked: mr.clicked()
        }
    }

    // Folder row (expanded/collapsed folder of tabs)
    component FolderRow: Rectangle {
        id: fr
        property string label: ""
        property bool expanded: false
        property int count: 0
        signal clicked()
        signal menuRequested(real sceneX, real sceneY)
        implicitHeight: 34
        radius: 8
        color: frMouse.containsMouse ? bar.browser.pop : "transparent"

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 8
            anchors.rightMargin: 8
            spacing: 7

            IconImage {
                name: fr.expanded ? "folder-open-symbolic" : "folder-symbolic"
                color: bar.browser.fg
                sourceSize: Qt.size(16, 16)
                width: 16; height: 16
            }
            Text {
                Layout.fillWidth: true
                text: fr.label
                color: bar.browser.fg
                font.pixelSize: 13
                elide: Text.ElideRight
            }
            Text {
                visible: fr.count > 0
                text: fr.count
                color: bar.browser.dim
                font.pixelSize: 11
            }
        }
        MouseArea {
            id: frMouse
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onPressed: (mouse) => {
                if (mouse.button === Qt.RightButton) {
                    const p = frMouse.mapToItem(null, mouse.x, mouse.y)
                    fr.menuRequested(p.x, p.y)
                    mouse.accepted = true
                } else if (mouse.button === Qt.LeftButton) {
                    fr.clicked()
                }
            }
        }
    }

    // Reusable tab row (pinned tabs and standard tabs)
    component TabRow: Rectangle {
        id: row
        required property int index
        required property string title
        required property string icon
        required property bool audible
        required property string url
        required property string kind
        required property string workspaceId
        required property string folderId
        readonly property string tabKind: kind || "normal"
        implicitHeight: 34
        radius: 8
        color: row.index === bar.browser.current
            ? bar.browser.hi
            : (rowMouse.containsMouse ? bar.browser.pop : "transparent")

        MouseArea {
            id: rowMouse
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onPressed: (mouse) => {
                if (mouse.button === Qt.RightButton) {
                    const t = bar.browser.tabs.get(row.index)
                    const p = rowMouse.mapToItem(null, mouse.x, mouse.y)
                    bar.openTabMenu(t, p.x, p.y)
                    mouse.accepted = true
                } else if (mouse.button === Qt.LeftButton) {
                    bar.browser.current = row.index
                }
            }
        }
        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 8
            anchors.rightMargin: row.tabKind === "normal" ? 3 : 8
            spacing: 7
            Favicon {
                size: 16
                url: row.url
                src: row.icon
                title: row.title
                audible: row.audible
                fallbackColor: bar.browser.dim
            }
            Text {
                Layout.fillWidth: true
                text: row.title
                color: bar.browser.fg
                font.pixelSize: 13
                elide: Text.ElideRight
            }
            Btn {
                visible: row.tabKind === "normal"
                implicitWidth: 24; implicitHeight: 24; label: "×"; tip: "Close tab"
                onClicked: bar.browser.closeTab(row.index)
            }
        }
    }

    // Compact tile for an Essentials tab (icon only)
    component EssentialTile: Rectangle {
        id: tile
        required property int index
        required property string kind
        required property string title
        required property string url
        required property string icon
        required property bool audible
        required property string workspaceId
        visible: (kind || "normal") === "essential" && workspaceId === bar.browser.activeWorkspaceId
        implicitWidth: 74
        implicitHeight: 46
        radius: 10
        color: tileMouse.containsMouse ? bar.browser.hi : bar.browser.pop

        Favicon {
            anchors.centerIn: parent
            size: 22
            url: tile.url
            src: tile.icon
            title: tile.title
            audible: tile.audible
            fallbackColor: bar.browser.dim
        }
        MouseArea {
            id: tileMouse
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onPressed: (mouse) => {
                if (mouse.button === Qt.RightButton) {
                    const t = bar.browser.tabs.get(tile.index)
                    const p = tileMouse.mapToItem(null, mouse.x, mouse.y)
                    bar.openTabMenu(t, p.x, p.y)
                    mouse.accepted = true
                } else if (mouse.button === Qt.LeftButton) {
                    bar.browser.current = tile.index
                }
            }
        }
        ToolTip.visible: tileMouse.containsMouse
        ToolTip.text: tile.title
        ToolTip.delay: 400
    }

    ColumnLayout {
        anchors.fill: parent; anchors.margins: 8; spacing: 8

        // Toolbar: search, navigation, menu (Adwaita icons)
        Item {
            Layout.fillWidth: true; implicitHeight: 32
            DragHandler { target: null; onActiveChanged: if (active) bar.browser.startSystemMove() }
            RowLayout {
                anchors.fill: parent; spacing: 4
                Btn {
                    icon: "system-search-symbolic"
                    tip: "Search tabs"
                    active: tabSearch.opened
                    onClicked: tabSearch.toggleSearch()
                }
                Item { Layout.fillWidth: true }
                Btn {
                    icon: "go-previous-symbolic"
                    tip: "Back (Alt+←)"
                    onClicked: if (bar.browser.view) bar.browser.view.goBack()
                }
                Btn {
                    icon: "go-next-symbolic"
                    tip: "Forward (Alt+→)"
                    onClicked: if (bar.browser.view) bar.browser.view.goForward()
                }
                Btn {
                    icon: "view-refresh-symbolic"
                    tip: "Reload (Ctrl+R)"
                    onClicked: if (bar.browser.view) bar.browser.view.reload()
                }
                Btn {
                    id: newTabBtn
                    icon: "list-add-symbolic"
                    tip: "New tab or folder"
                    active: plusMenu.opened
                    onClicked: {
                        plusMenu.close()
                        bar.newTabRequested()
                    }
                    onHoveredChanged: {
                        if (hovered) {
                            plusCloseTimer.stop()
                            plusOpenTimer.restart()
                        } else {
                            plusOpenTimer.stop()
                            plusCloseTimer.restart()
                        }
                    }
                }
                Btn {
                    id: menuBtn
                    icon: "open-menu-symbolic"; tip: "Menu"
                    onClicked: appMenu.opened ? appMenu.close() : appMenu.open()
                }
            }
        }

        // Address / search field
        Item {
            Layout.fillWidth: true
            implicitHeight: 34

            TextField {
                id: address
                anchors.fill: parent
                leftPadding: 36; rightPadding: 36
                horizontalAlignment: TextInput.AlignHCenter
                placeholderText: "Search or enter address"
                placeholderTextColor: bar.browser.dim
                color: bar.browser.fg
                selectByMouse: true
                font.pixelSize: 13
                background: Rectangle {
                    color: bar.browser.pop
                    radius: 8
                    border.color: "transparent"
                    border.width: 1
                }
                onActiveFocusChanged: {
                    if (activeFocus) {
                        text = bar.currentUrl
                        selectAll()
                    } else {
                        bar.syncAddress()
                    }
                }
                onAccepted: {
                    if (text.trim() !== "") bar.browser.go(text, false)
                    focus = false
                }
                onEditingFinished: bar.syncAddress()
            }

            Btn {
                anchors.left: parent.left
                anchors.leftMargin: 4
                anchors.verticalCenter: parent.verticalCenter
                implicitWidth: 26; implicitHeight: 26
                icon: "edit-copy-symbolic"
                tip: "Copy link"
                onClicked: bar.copyText(bar.currentUrl)
            }

            Btn {
                anchors.right: parent.right
                anchors.rightMargin: 4
                anchors.verticalCenter: parent.verticalCenter
                implicitWidth: 26; implicitHeight: 26
                icon: "view-more-symbolic"
            }
        }

        // Essentials tabs: compact icon grid, global and permanent
        GridLayout {
            visible: bar.browser.essentialTabCount > 0
            Layout.fillWidth: true
            columns: 3
            rowSpacing: 8
            columnSpacing: 8
            Repeater {
                model: bar.browser.tabs
                EssentialTile {
                    Layout.preferredWidth: 74
                    Layout.preferredHeight: 46
                }
            }
        }

        // Folders of the active workspace (between Essentials and Pinned tabs)
        ColumnLayout {
            visible: bar.browser.tabRevision >= 0
                && bar.browser.folderCountForWorkspace(bar.browser.activeWorkspaceId) > 0
            Layout.fillWidth: true
            spacing: 4
            Repeater {
                model: bar.browser.tabFolders
                ColumnLayout {
                    id: folderBlock
                    required property string folderId
                    required property string name
                    required property string workspaceId
                    required property bool expanded
                    visible: folderBlock.workspaceId === bar.browser.activeWorkspaceId
                    Layout.fillWidth: true
                    spacing: 2

                    FolderRow {
                        Layout.fillWidth: true
                        label: folderBlock.name
                        expanded: folderBlock.expanded
                        count: bar.browser.tabRevision >= 0
                            ? bar.browser.folderTabCount(folderBlock.folderId) : 0
                        onClicked: bar.browser.toggleFolder(folderBlock.folderId)
                        onMenuRequested: (sceneX, sceneY) =>
                            bar.browser.openFolderContextMenu(folderBlock.folderId, sceneX, sceneY)
                    }

                    ColumnLayout {
                        visible: folderBlock.expanded
                        Layout.fillWidth: true
                        Layout.leftMargin: 14
                        spacing: 2
                        Repeater {
                            model: bar.browser.tabs
                            TabRow {
                                Layout.fillWidth: true
                                visible: folderId === folderBlock.folderId
                                    && workspaceId === bar.browser.activeWorkspaceId
                            }
                        }
                    }
                }
            }
        }

        // Pinned tabs of the active workspace
        ColumnLayout {
            visible: bar.browser.pinnedTabCount > 0
            Layout.fillWidth: true
            spacing: 4
            Repeater {
                model: bar.browser.tabs
                TabRow {
                    Layout.fillWidth: true
                    visible: tabKind === "pinned" && workspaceId === bar.browser.activeWorkspaceId
                }
            }
        }

        // Scrollable section: standard tabs
        Flickable {
            id: flick
            Layout.fillWidth: true; Layout.fillHeight: true
            clip: true
            contentWidth: width
            contentHeight: contentCol.implicitHeight
            flickableDirection: Flickable.VerticalFlick
            boundsBehavior: Flickable.StopAtBounds
            ScrollBar.vertical: OverlayScrollBar { policy: ScrollBar.AsNeeded }

            ColumnLayout {
                id: contentCol
                width: flick.width
                spacing: 4

                // List of standard tabs (separated from pinned tabs)
                ColumnLayout {
                    visible: bar.browser.showTabs
                    Layout.fillWidth: true
                    spacing: 4

                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: 1
                        color: bar.browser.hi
                        Layout.topMargin: 4
                        Layout.bottomMargin: 2
                        Layout.leftMargin: 4
                        Layout.rightMargin: 4
                    }

                    Text {
                        text: "Tabs"
                        color: bar.browser.dim
                        font.pixelSize: 12
                        Layout.leftMargin: 4; Layout.topMargin: 2
                    }

                    Repeater {
                        model: bar.browser.tabs
                        TabRow {
                            Layout.fillWidth: true
                            visible: tabKind === "normal" && folderId === ""
                                && workspaceId === bar.browser.activeWorkspaceId
                        }
                    }
                }
            }

            // Scroll area: captures horizontal trackpad swipes
            // while keeping vertical scrolling of the list.
            MouseArea {
                id: flickWheelArea
                x: 0; y: 0
                width: flick.width
                height: Math.max(flick.height, flick.contentHeight)
                z: 1000
                acceptedButtons: Qt.NoButton
                onWheel: (wheel) => {
                    const dx = wheel.pixelDelta.x !== 0 ? wheel.pixelDelta.x : wheel.angleDelta.x
                    const dy = wheel.pixelDelta.y !== 0 ? wheel.pixelDelta.y : wheel.angleDelta.y
                    if (bar.handleSwipeDelta(dx, dy)) {
                        wheel.accepted = true
                        return
                    }
                    if (Math.abs(dy) > Math.abs(dx)) {
                        const step = wheel.pixelDelta.y !== 0 ? wheel.pixelDelta.y : wheel.angleDelta.y / 2
                        const maxY = Math.max(0, flick.contentHeight - flick.height)
                        flick.contentY = Math.max(0, Math.min(maxY, flick.contentY - step))
                    }
                    wheel.accepted = true
                }
            }
        }

        // Status bar: media playback (YouTube) and download progress
        ColumnLayout {
            visible: bar.browser.mediaAvailable || bar.browser.activeDownloadInfo !== null
            Layout.fillWidth: true
            spacing: 6

            // Controls for current media playing in a tab
            Rectangle {
                id: mediaCard
                visible: bar.browser.mediaAvailable
                Layout.fillWidth: true
                implicitHeight: 44
                radius: 12
                color: bar.browser.pop
                property int noteSeq: 0

                function spawnNote() {
                    if (!bar.browser.mediaPlaying || bar.browser.mediaMuted)
                        return
                    noteModel.append({
                        uid: ++noteSeq,
                        glyph: Math.random() < 0.5 ? "♪" : "♫",
                        startX: 9 + Math.random() * 10,
                        startY: 8 + Math.random() * 6,
                        drift: (Math.random() - 0.5) * 18,
                        riseBy: 36 + Math.random() * 14,
                        fontSize: 11 + Math.round(Math.random() * 4),
                        tilt: (Math.random() - 0.5) * 24,
                        dur: 1500 + Math.round(Math.random() * 400)
                    })
                }
                function removeNote(uid) {
                    for (let i = 0; i < noteModel.count; i++) {
                        if (noteModel.get(i).uid === uid) {
                            noteModel.remove(i)
                            break
                        }
                    }
                }
                onVisibleChanged: if (!visible) noteModel.clear()

                // Small notes rising from the icon and fading out.
                Item {
                    id: noteLayer
                    anchors.fill: parent
                    z: 10

                    ListModel { id: noteModel }
                    Repeater {
                        model: noteModel
                        delegate: Text {
                            id: noteText
                            required property int uid
                            required property string glyph
                            required property real startX
                            required property real startY
                            required property real drift
                            required property real riseBy
                            required property int fontSize
                            required property real tilt
                            required property int dur
                            x: startX
                            y: startY
                            text: glyph
                            color: bar.browser.fg
                            opacity: 0
                            font.pixelSize: fontSize
                            font.bold: true
                            transform: Rotation {
                                origin.x: noteText.width / 2
                                origin.y: noteText.height / 2
                                angle: noteText.tilt
                            }
                            ParallelAnimation {
                                id: noteAnim
                                NumberAnimation {
                                    target: noteText; property: "y"
                                    from: noteText.startY; to: noteText.startY - noteText.riseBy
                                    duration: noteText.dur; easing.type: Easing.OutCubic
                                }
                                NumberAnimation {
                                    target: noteText; property: "x"
                                    from: noteText.startX; to: noteText.startX + noteText.drift
                                    duration: noteText.dur; easing.type: Easing.InOutSine
                                }
                                SequentialAnimation {
                                    NumberAnimation { target: noteText; property: "opacity"; from: 0; to: 0.75; duration: 180 }
                                    PauseAnimation { duration: Math.max(200, noteText.dur - 780) }
                                    NumberAnimation { target: noteText; property: "opacity"; to: 0; duration: 600 }
                                }
                                NumberAnimation {
                                    target: noteText; property: "scale"
                                    from: 0.8; to: 1.05
                                    duration: noteText.dur; easing.type: Easing.OutCubic
                                }
                                onFinished: mediaCard.removeNote(noteText.uid)
                            }
                            Component.onCompleted: noteAnim.start()
                        }
                    }
                }

                Timer {
                    interval: 620
                    repeat: true
                    triggeredOnStart: true
                    running: mediaCard.visible && bar.browser.mediaPlaying && !bar.browser.mediaMuted
                    onTriggered: mediaCard.spawnNote()
                }

                // Click on the bar: return to the tab playing the media.
                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.LeftButton
                    cursorShape: Qt.PointingHandCursor
                    onClicked: bar.browser.openMediaTab()
                }

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 10
                    anchors.rightMargin: 6
                    spacing: 2

                    Favicon {
                        size: 22
                        url: bar.browser.mediaSourceUrl
                        src: bar.browser.mediaSourceIcon
                        title: bar.browser.mediaSourceTitle
                    }
                    Item { implicitWidth: 4 }
                    Item {
                        Layout.fillWidth: true
                        implicitHeight: 26
                        MediaButton {
                            anchors.centerIn: parent
                            icon: "media-skip-backward-symbolic"
                            tip: "Previous"
                            onClicked: bar.browser.mediaAction("prev")
                        }
                    }
                    Item {
                        Layout.fillWidth: true
                        implicitHeight: 26
                        MediaButton {
                            anchors.centerIn: parent
                            icon: bar.browser.mediaPlaying ? "media-playback-pause-symbolic" : "media-playback-start-symbolic"
                            tip: bar.browser.mediaPlaying ? "Pause" : "Play"
                            onClicked: bar.browser.mediaAction("toggle")
                        }
                    }
                    Item {
                        Layout.fillWidth: true
                        implicitHeight: 26
                        MediaButton {
                            anchors.centerIn: parent
                            icon: "media-skip-forward-symbolic"
                            tip: "Next"
                            onClicked: bar.browser.mediaAction("next")
                        }
                    }
                    Item {
                        Layout.fillWidth: true
                        implicitHeight: 26
                        MediaButton {
                            anchors.centerIn: parent
                            icon: bar.browser.mediaMuted ? "audio-volume-muted-symbolic" : "audio-volume-high-symbolic"
                            tip: bar.browser.mediaMuted ? "Unmute" : "Mute"
                            onClicked: bar.browser.mediaAction("mute")
                        }
                    }
                }
            }

            // Current download progress
            Rectangle {
                id: downloadCard
                readonly property var info: bar.browser.activeDownloadInfo
                readonly property real ratio: {
                    if (!info) return 0
                    const total = Number(info.total)
                    if (total > 0)
                        return Math.max(0, Math.min(1, Number(info.received) / total))
                    return 0
                }
                visible: info !== null
                Layout.fillWidth: true
                implicitHeight: 42
                radius: 12
                color: bar.browser.pop
                clip: true

                RowLayout {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.bottom: progressTrack.top
                    anchors.leftMargin: 10
                    anchors.rightMargin: 10
                    spacing: 8

                    IconImage {
                        name: "folder-download-symbolic"
                        color: bar.browser.fg
                        sourceSize: Qt.size(16, 16)
                        width: 16; height: 16
                    }
                    Text {
                        Layout.fillWidth: true
                        text: downloadCard.info ? downloadCard.info.name : ""
                        color: bar.browser.fg
                        font.pixelSize: 12
                        elide: Text.ElideMiddle
                    }
                    Text {
                        text: downloadCard.info && downloadCard.info.paused
                            ? "Paused"
                            : (downloadCard.info && Number(downloadCard.info.total) > 0
                                ? Math.round(downloadCard.ratio * 100) + " %" : "…")
                        color: bar.browser.dim
                        font.pixelSize: 11
                    }
                    Btn {
                        implicitWidth: 24; implicitHeight: 24
                        icon: "window-close-symbolic"
                        tip: "Remove download"
                        onClicked: {
                            const info = downloadCard.info
                            if (info) bar.browser.removeDownload(info.key)
                        }
                    }
                }

                Rectangle {
                    id: progressTrack
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    height: 4
                    color: bar.browser.hi
                    Rectangle {
                        height: parent.height
                        visible: downloadCard.info && Number(downloadCard.info.total) > 0
                        width: visible ? parent.width * downloadCard.ratio : 0
                        color: bar.browser.accent
                    }
                }
            }
        }

        // Bottom bar: library, workspaces, create workspace
        RowLayout {
            Layout.fillWidth: true; spacing: 4
            Btn {
                icon: "user-home-symbolic"
                tip: "Library"
                active: false
                onClicked: bar.libraryRequested()
            }
            Item {
                Layout.fillWidth: true; implicitHeight: 24
                Row {
                    anchors.centerIn: parent
                    spacing: 4
                    Repeater {
                        model: bar.browser.workspaces
                        Item {
                            required property int index
                            required property string name
                            width: 18; height: 18
                            Rectangle {
                                anchors.centerIn: parent
                                width: index === bar.browser.currentWorkspace ? 16 : 7
                                height: 7; radius: 3.5
                                color: index === bar.browser.currentWorkspace ? bar.browser.fg : bar.browser.dim
                                Behavior on width { NumberAnimation { duration: 120 } }
                            }
                            MouseArea {
                                id: wsDotMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                onClicked: bar.browser.switchWorkspace(index)
                            }
                            ToolTip.visible: wsDotMouse.containsMouse
                            ToolTip.text: name
                            ToolTip.delay: 500
                        }
                    }
                }
            }
            Btn {
                icon: "list-add-symbolic"
                tip: "New workspace"
                onClicked: bar.browser.addWorkspace()
            }
        }
    }

    // Tab search in the active workspace (page name or URL)
    Rectangle {
        id: tabSearch
        property bool opened: false
        property var results: []
        z: 200
        x: 8
        width: bar.width - 16
        height: searchCol.implicitHeight + 12
        y: opened ? 42 : -(height + 8)
        radius: 10
        color: bar.browser.pop
        border.color: bar.browser.hi
        border.width: 1
        visible: opened || opacity > 0.001
        opacity: opened ? 1 : 0
        Behavior on y { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
        Behavior on opacity { NumberAnimation { duration: 130 } }

        // Blocks clicks and scrolling to the sidebar underneath
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
            onWheel: (wheel) => wheel.accepted = true
        }

        function refresh() {
            const q = searchInput.text.trim().toLowerCase()
            const out = []
            for (let i = 0; i < bar.browser.tabs.count; i++) {
                const t = bar.browser.tabs.get(i)
                if (t.workspaceId !== bar.browser.activeWorkspaceId) continue
                const title = (t.title || "").toLowerCase()
                const url = (t.url || t.startUrl || "").toLowerCase()
                if (q === "" || title.indexOf(q) >= 0 || url.indexOf(q) >= 0) {
                    out.push({
                        tabId: t.id,
                        title: t.title || t.url || "New tab",
                        url: t.url || t.startUrl || "",
                        icon: t.icon || "",
                        audible: !!t.audible,
                        kind: t.kind || "normal"
                    })
                }
            }
            results = out
            if (out.length > 0) resultsList.currentIndex = 0
        }
        function openSearch() {
            opened = true
            searchInput.text = ""
            refresh()
            Qt.callLater(function() { searchInput.forceActiveFocus() })
        }
        function closeSearch() {
            opened = false
            searchInput.focus = false
        }
        function toggleSearch() {
            if (opened) closeSearch()
            else openSearch()
        }
        function accept(i) {
            const r = results[i]
            if (!r) return
            const idx = bar.browser.tabIndexById(r.tabId)
            closeSearch()
            if (idx >= 0) bar.browser.current = idx
        }

        ColumnLayout {
            id: searchCol
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: 6
            spacing: 4

            RowLayout {
                Layout.fillWidth: true
                spacing: 6

                TextField {
                    id: searchInput
                    Layout.fillWidth: true
                    placeholderText: "Search (name or URL)"
                    placeholderTextColor: bar.browser.dim
                    color: bar.browser.fg
                    font.pixelSize: 13
                    leftPadding: 8
                    rightPadding: 8
                    topPadding: 5
                    bottomPadding: 5
                    selectByMouse: true
                    background: Rectangle {
                        color: bar.browser.bg
                        radius: 7
                        border.color: bar.browser.hi
                        border.width: 1
                    }
                    onTextEdited: tabSearch.refresh()
                    onAccepted: tabSearch.accept(resultsList.currentIndex)
                    Keys.onDownPressed: (event) => {
                        resultsList.incrementCurrentIndex()
                        resultsList.positionViewAtIndex(resultsList.currentIndex, ListView.Contain)
                        event.accepted = true
                    }
                    Keys.onUpPressed: (event) => {
                        resultsList.decrementCurrentIndex()
                        resultsList.positionViewAtIndex(resultsList.currentIndex, ListView.Contain)
                        event.accepted = true
                    }
                    Keys.onEscapePressed: (event) => {
                        tabSearch.closeSearch()
                        event.accepted = true
                    }
                }
                Btn {
                    implicitWidth: 26; implicitHeight: 26
                    label: "✕"
                    tip: "Close"
                    onClicked: tabSearch.closeSearch()
                }
            }

            Text {
                visible: tabSearch.results.length > 0
                text: tabSearch.results.length + (tabSearch.results.length === 1 ? " tab" : " tabs")
                color: bar.browser.dim
                font.pixelSize: 11
                Layout.leftMargin: 4
            }

            ListView {
                id: resultsList
                visible: tabSearch.results.length > 0
                Layout.fillWidth: true
                Layout.preferredHeight: Math.min(count, 6) * 44
                clip: true
                model: tabSearch.results
                spacing: 2
                boundsBehavior: Flickable.StopAtBounds
                ScrollBar.vertical: OverlayScrollBar { policy: ScrollBar.AsNeeded }

                delegate: Rectangle {
                    id: resultRow
                    required property var modelData
                    required property int index
                    width: ListView.view ? ListView.view.width : 0
                    height: 42
                    radius: 7
                    color: ListView.isCurrentItem
                        ? bar.browser.hi
                        : (resultMouse.containsMouse ? bar.browser.pop : "transparent")

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 8
                        anchors.rightMargin: 8
                        spacing: 8

                        Favicon {
                            size: 16
                            url: resultRow.modelData.url
                            src: resultRow.modelData.icon
                            title: resultRow.modelData.title
                            audible: resultRow.modelData.audible
                            fallbackColor: bar.browser.dim
                        }
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 0
                            Text {
                                Layout.fillWidth: true
                                text: resultRow.modelData.title
                                color: bar.browser.fg
                                font.pixelSize: 12
                                elide: Text.ElideRight
                            }
                            Text {
                                Layout.fillWidth: true
                                text: bar.displayUrl(resultRow.modelData.url)
                                color: bar.browser.dim
                                font.pixelSize: 10
                                elide: Text.ElideRight
                            }
                        }
                    }
                    MouseArea {
                        id: resultMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        onEntered: resultsList.currentIndex = resultRow.index
                        onClicked: tabSearch.accept(resultRow.index)
                    }
                }
            }

            Text {
                visible: tabSearch.results.length === 0
                Layout.fillWidth: true
                Layout.topMargin: 8
                Layout.bottomMargin: 6
                horizontalAlignment: Text.AlignHCenter
                text: searchInput.text.trim() === "" ? "No tabs in this workspace" : "No tabs found"
                color: bar.browser.dim
                font.pixelSize: 12
            }
        }
    }

    // New tab / folder menu, opened on hover
    Popup {
        id: plusMenu
        parent: bar
        width: 190; padding: 6
        x: Math.max(8, bar.width - width - 8)
        y: 42
        modal: false
        closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside
        background: Rectangle {
            color: bar.browser.pop
            border.color: bar.browser.hi
            radius: 10
        }
        contentItem: Column {
            width: 178
            spacing: 2
            HoverHandler {
                id: plusMenuHover
                onHoveredChanged: {
                    if (hovered)
                        plusCloseTimer.stop()
                    else if (!newTabBtn.hovered)
                        plusCloseTimer.restart()
                }
            }
            MenuRow {
                width: parent.width
                label: "New tab"
                onClicked: {
                    plusMenu.close()
                    bar.newTabRequested()
                }
            }
            MenuRow {
                width: parent.width
                label: "New folder"
                onClicked: {
                    plusMenu.close()
                    bar.browser.openNewFolderDialog(bar.browser.activeWorkspaceId, "")
                }
            }
        }
        onClosed: plusOpenTimer.stop()
    }
    Timer {
        id: plusOpenTimer
        interval: 120
        repeat: false
        onTriggered: if (newTabBtn.hovered) plusMenu.open()
    }
    Timer {
        id: plusCloseTimer
        interval: 250
        repeat: false
        onTriggered: if (!newTabBtn.hovered && !plusMenuHover.hovered) plusMenu.close()
    }

    // Main menu
    Popup {
        id: appMenu
        parent: bar
        width: 232; padding: 6
        x: bar.width - width - 8
        y: 42
        modal: false
        closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside
        background: Rectangle {
            color: bar.browser.pop
            border.color: bar.browser.hi
            radius: 10
        }
        contentItem: Column {
            width: 220
            spacing: 2
            MenuRow {
                label: (bar.browser.pinned ? "✓  " : "    ") + "Never hide the sidebar"
                shortcut: "Ctrl+S"
                onClicked: { bar.browser.pinned = !bar.browser.pinned; appMenu.close() }
            }
            MenuRow {
                label: "Minimize"
                shortcut: "Ctrl+M"
                onClicked: { appMenu.close(); bar.browser.showMinimized() }
            }
            MenuRow {
                label: bar.browser.visibility === Window.Maximized ? "Restore" : "Maximize"
                shortcut: "F11"
                onClicked: {
                    appMenu.close()
                    bar.browser.visibility === Window.Maximized ? bar.browser.showNormal() : bar.browser.showMaximized()
                }
            }
            MenuRow {
                label: "New tab"
                shortcut: "Ctrl+T"
                onClicked: { appMenu.close(); bar.newTabRequested() }
            }
            MenuRow {
                label: "Settings"
                shortcut: "Ctrl+,"
                onClicked: { appMenu.close(); bar.browser.openSettings() }
            }
            MenuRow {
                label: "Quit"
                shortcut: "Ctrl+Q"
                onClicked: { appMenu.close(); Qt.quit() }
            }
        }
    }
}

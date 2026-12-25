import QtQuick
import QtQuick.Window
import QtWebEngine
import "settings"
import Menus 1.0

Window {
    id: root
    width: 1200; height: 800; visible: true
    flags: Qt.Window | Qt.FramelessWindowHint
    title: view ? view.title : "Kumo"
    color: bg

    SettingsStore { id: settingsStore }
    readonly property var settings: settingsStore
    readonly property bool dark: settings.theme === "dark"
        || (settings.theme === "system" && Qt.styleHints.colorScheme === Qt.Dark)
    readonly property color accent: dark ? "#78aeed" : "#3584e4"
    readonly property color bg: dark ? "#222226" : "#fafafb"
    readonly property color side: dark ? "#2e2e32" : "#ebebed"
    readonly property color pop: dark ? "#36363a" : "#ffffff"
    readonly property color hi: dark ? "#48484c" : "#dcdce0"
    readonly property color fg: dark ? "#ffffff" : "#222226"
    readonly property color dim: dark ? "#a5a5aa" : "#6e6e73"

    property int current: -1
    property var view: null
    property bool pinned: false
    property bool showTabs: true
    property bool hovered: false
    property int essentialTabCount: 0
    property int pinnedTabCount: 0
    property string activeWorkspaceId: ""
    property int currentWorkspace: 0
    property var workspaceActiveTab: ({})
    property int workspaceSeq: 1
    property int tabRevision: 0
    property bool libraryOpen: false
    readonly property alias tabs: tabModel
    readonly property alias workspaces: workspaceModel

    onPinnedChanged: if (settings.pinned !== pinned) settings.pinned = pinned
    onShowTabsChanged: if (settings.showTabs !== showTabs) settings.showTabs = showTabs
    onDarkChanged: webTheme.setDark(dark)
    Connections {
        target: settingsStore
        function onPinnedChanged() { if (root.pinned !== settingsStore.pinned) root.pinned = settingsStore.pinned }
        function onShowTabsChanged() { if (root.showTabs !== settingsStore.showTabs) root.showTabs = settingsStore.showTabs }
    }

    function sync() { view = current >= 0 ? views.itemAt(current) : null }
    onCurrentChanged: sync()

    function workspaceIndexById(wsId) {
        for (let i = 0; i < workspaceModel.count; i++)
            if (workspaceModel.get(i).wsId === wsId) return i
        return -1
    }
    function workspaceName(wsId) {
        const i = workspaceIndexById(wsId)
        return i >= 0 ? workspaceModel.get(i).name : ""
    }
    function countWorkspaceTabs(wsId, kind) {
        let n = 0
        for (let i = 0; i < tabModel.count; i++) {
            const t = tabModel.get(i)
            if (t.workspaceId === wsId && (t.kind || "normal") === kind) n++
        }
        return n
    }
    function addTab(url, kind, title, wsId) {
        const k = kind || "normal"
        const u = url || ""
        const w = wsId || activeWorkspaceId
        tabModel.append({
            id: "tab_" + Date.now() + "_" + tabModel.count,
            startUrl: u,
            title: title || "Nouvel onglet",
            icon: "",
            url: u,
            kind: k,
            pinnedUrl: k === "normal" ? "" : u,
            workspaceId: w
        })
        updateTabCounts()
        return tabModel.count - 1
    }
    function newTab(url) {
        const i = addTab(url, "normal", "Nouvel onglet")
        current = i
        sync()
    }
    /// Workspace initial : 6 Essentials + 1 onglet épinglé (page d'accueil).
    function createDefaultWorkspace() {
        workspaceModel.append({ wsId: "ws_personal", name: "Personnel" })
        currentWorkspace = 0
        activeWorkspaceId = "ws_personal"
        const defaults = (typeof bookmarks !== "undefined" && bookmarks) ? bookmarks : []
        const essentials = defaults.slice(0, 6)
        for (let i = 0; i < essentials.length; i++) {
            const b = essentials[i]
            addTab(b.url || "", "essential", b.title || "Essentials")
        }
        const pinnedIndex = addTab(settings.homePage, "pinned", "Accueil")
        current = pinnedIndex
        updateTabCounts()
        sync()
    }
    /// Crée un workspace nommé automatiquement avec un onglet Accueil épinglé.
    function addWorkspace() {
        const id = "ws_" + Date.now() + "_" + workspaceModel.count
        const index = workspaceModel.count
        workspaceSeq++
        workspaceModel.append({ wsId: id, name: "Workspace " + workspaceSeq })
        const pinnedIndex = addTab(settings.homePage, "pinned", "Accueil", id)
        const pinnedId = tabModel.get(pinnedIndex).id
        activateWorkspace(index, pinnedId)
        return index
    }
    function renameWorkspace(index, name) {
        if (index < 0 || index >= workspaceModel.count) return
        const n = String(name || "").trim()
        if (n === "") return
        workspaceModel.setProperty(index, "name", n)
    }
    /// Bascule vers un workspace en mémorisant l'onglet actif de chacun.
    function activateWorkspace(index, tabId) {
        if (index < 0 || index >= workspaceModel.count) return
        if (activeWorkspaceId !== "" && current >= 0 && current < tabModel.count) {
            const cur = tabModel.get(current)
            if (cur.workspaceId === activeWorkspaceId) {
                const map = Object.assign({}, workspaceActiveTab)
                map[activeWorkspaceId] = cur.id
                workspaceActiveTab = map
            }
        }
        currentWorkspace = index
        activeWorkspaceId = workspaceModel.get(index).wsId
        let target = -1
        if (tabId)
            target = tabIndexById(tabId)
        if (target >= 0 && tabModel.get(target).workspaceId !== activeWorkspaceId)
            target = -1
        if (target < 0) {
            const remembered = workspaceActiveTab[activeWorkspaceId]
            if (remembered) {
                target = tabIndexById(remembered)
                if (target >= 0 && tabModel.get(target).workspaceId !== activeWorkspaceId)
                    target = -1
            }
        }
        if (target < 0) {
            for (let i = 0; i < tabModel.count; i++) {
                const t = tabModel.get(i)
                if (t.workspaceId === activeWorkspaceId && (t.kind || "normal") === "pinned") {
                    target = i
                    break
                }
            }
        }
        if (target < 0) {
            for (let i = 0; i < tabModel.count; i++) {
                if (tabModel.get(i).workspaceId === activeWorkspaceId) { target = i; break }
            }
        }
        if (target < 0)
            target = addTab("", "normal", "Nouvel onglet", activeWorkspaceId)
        current = target
        updateTabCounts()
        sync()
    }
    function switchWorkspace(index) {
        activateWorkspace(index)
    }
    function deleteWorkspace(index) {
        if (workspaceModel.count <= 1) return
        if (index < 0 || index >= workspaceModel.count) return
        const wsId = workspaceModel.get(index).wsId
        const wasActive = index === currentWorkspace
        const fallback = wasActive
            ? Math.min(index, workspaceModel.count - 2)
            : (index < currentWorkspace ? currentWorkspace - 1 : currentWorkspace)
        for (let i = tabModel.count - 1; i >= 0; i--) {
            if (tabModel.get(i).workspaceId === wsId) {
                tabModel.remove(i)
                if (i < current) current--
            }
        }
        if (current >= tabModel.count) current = tabModel.count - 1
        workspaceModel.remove(index)
        const map = Object.assign({}, workspaceActiveTab)
        delete map[wsId]
        workspaceActiveTab = map
        if (wasActive) {
            currentWorkspace = -1
            activeWorkspaceId = ""
            activateWorkspace(fallback)
        } else {
            currentWorkspace = fallback
            updateTabCounts()
            sync()
        }
    }
    function moveTabToWorkspace(tabId, wsId) {
        const i = tabIndexById(tabId)
        if (i < 0 || workspaceIndexById(wsId) < 0) return
        const t = tabModel.get(i)
        if (t.workspaceId === wsId) return
        const wasCurrent = i === current && t.workspaceId === activeWorkspaceId
        tabModel.setProperty(i, "workspaceId", wsId)
        if (wasCurrent) {
            let target = -1
            for (let k = 0; k < tabModel.count; k++) {
                if (tabModel.get(k).workspaceId === activeWorkspaceId) { target = k; break }
            }
            if (target < 0)
                target = addTab("", "normal", "Nouvel onglet", activeWorkspaceId)
            current = target
        }
        const map = Object.assign({}, workspaceActiveTab)
        if (map[activeWorkspaceId] === tabId) delete map[activeWorkspaceId]
        workspaceActiveTab = map
        updateTabCounts()
        sync()
    }
    function openWorkspaceTab(wsId, tabId) {
        const index = workspaceIndexById(wsId)
        if (index < 0) return
        activateWorkspace(index, tabId)
        libraryOpen = false
    }
    function cycleTab(dir) {
        const idxs = []
        for (let i = 0; i < tabModel.count; i++)
            if (tabModel.get(i).workspaceId === activeWorkspaceId) idxs.push(i)
        if (idxs.length === 0) return
        let pos = idxs.indexOf(current)
        if (pos < 0) pos = 0
        current = idxs[(pos + (dir || 1) + idxs.length) % idxs.length]
    }
    function tabIndexById(id) {
        for (let i = 0; i < tabModel.count; i++)
            if (tabModel.get(i).id === id) return i
        return -1
    }
    function updateTabCounts() {
        let essentials = 0
        let pinnedTabs = 0
        for (let i = 0; i < tabModel.count; i++) {
            const t = tabModel.get(i)
            if (t.workspaceId !== activeWorkspaceId) continue
            const k = t.kind || "normal"
            if (k === "essential") essentials++
            else if (k === "pinned") pinnedTabs++
        }
        essentialTabCount = essentials
        pinnedTabCount = pinnedTabs
        tabRevision++
    }
    /// Change l'état d'un onglet : "normal", "pinned" ou "essential".
    function setTabKind(tabId, kind) {
        const i = tabIndexById(tabId)
        if (i < 0) return
        const t = tabModel.get(i)
        const prev = t.kind || "normal"
        if (prev === kind) return
        if (kind === "normal") {
            tabModel.setProperty(i, "pinnedUrl", "")
        } else if (prev === "normal" || !t.pinnedUrl) {
            tabModel.setProperty(i, "pinnedUrl", t.url || t.startUrl)
        }
        tabModel.setProperty(i, "kind", kind)
        updateTabCounts()
    }
    function resetPinnedTab(tabId) {
        const i = tabIndexById(tabId)
        if (i < 0) return
        const t = tabModel.get(i)
        if (!t.pinnedUrl) return
        tabModel.setProperty(i, "url", t.pinnedUrl)
        const v = views.itemAt(i)
        if (v) v.url = t.pinnedUrl
    }
    function closeTab(i, force) {
        if (i < 0 || i >= tabModel.count) return
        const closing = tabModel.get(i)
        const kind = closing.kind || "normal"
        // Les onglets épinglés/essentiels ne se ferment pas par raccourci
        if (!force && kind !== "normal") return
        const wsId = closing.workspaceId || activeWorkspaceId
        const wasCurrent = i === current
        tabModel.remove(i)
        if (i < current) current--
        if (wasCurrent) {
            let target = -1
            let remaining = 0
            for (let k = 0; k < tabModel.count; k++) {
                if (tabModel.get(k).workspaceId === wsId) {
                    remaining++
                    target = k
                    if (k >= i) break
                }
            }
            if (remaining === 0 && wsId === activeWorkspaceId) {
                target = addTab("", "normal", "Nouvel onglet", activeWorkspaceId)
                palette.show(true)
            }
            current = target
        }
        updateTabCounts()
        sync()
    }
    function resolve(text) {
        const t = text.trim()
        if (/^[a-z]+:\/\//i.test(t)) return t
        if (/^localhost(:\d+)?(\/\S*)?$/.test(t)) return "http://" + t
        if (/^(\d{1,3}(\.\d{1,3}){3}|[^\s\/]+\.[a-z]{2,})(:\d+)?(\/\S*)?$/i.test(t)) return "https://" + t
        return settings.searchUrl(t)
    }
    function go(text, inNewTab) {
        if (inNewTab || !view) newTab(resolve(text))
        else view.url = resolve(text)
    }

    ListModel { id: tabModel }
    ListModel { id: workspaceModel }
    ListModel { id: historyModel }
    readonly property alias history: historyModel
    property var webProfile: null
    WebEngineProfilePrototype { id: webProfilePrototype; storageName: "kumo" }

    function recordHistory(u) {
        if (!/^https?:\/\//i.test(u)) return
        for (let i = 0; i < historyModel.count; i++)
            if (historyModel.get(i).url === u) return
        historyModel.insert(0, {title: u, url: u})
        if (historyModel.count > 50) historyModel.remove(50)
    }
    function updateHistoryTitle(u, t) {
        if (!t) return
        for (let i = 0; i < historyModel.count; i++)
            if (historyModel.get(i).url === u) { historyModel.setProperty(i, "title", t); break }
    }

    Item {
        anchors.fill: parent
        anchors.leftMargin: root.pinned ? sidebar.width : 0
        Repeater {
            id: views
            model: tabModel
            onItemAdded: root.sync()
            onItemRemoved: root.sync()
            delegate: BrowserTab {
                required property int index
                required property string startUrl
                anchors.fill: parent
                visible: index === root.current
                browser: root
                profile: webProfile
                url: startUrl
                onUrlChanged: {
                    tabModel.setProperty(index, "url", url.toString())
                    root.recordHistory(url.toString())
                }
                onTitleChanged: {
                    tabModel.setProperty(index, "title", title)
                    root.updateHistoryTitle(url.toString(), title)
                }
                onIconChanged: tabModel.setProperty(index, "icon", icon)
                onNewWindowRequested: request => {
                    root.newTab("")
                    const v = views.itemAt(root.current)
                    if (v) v.openRequest(request)
                }
                onWindowCloseRequested: root.closeTab(index)
            }
        }
    }

    // Zone de survol sur le bord gauche
    Item {
        width: 6; height: parent.height
        HoverHandler { id: edge; onHoveredChanged: root.updateHover() }
    }
    Sidebar {
        id: sidebar
        browser: root
        height: parent.height
        x: root.pinned || root.hovered ? 0 : -width
        Behavior on x { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
        onPointerChanged: root.updateHover()
        onNewTabRequested: palette.show(true)
        onLibraryRequested: root.libraryOpen = !root.libraryOpen
    }
    Timer { id: hideTimer; interval: 350; onTriggered: root.hovered = false }
    function updateHover() {
        if (edge.hovered || sidebar.pointer) { hideTimer.stop(); hovered = true }
        else hideTimer.restart()
    }

    // Redimensionnement (droite, bas, coin)
    MouseArea { anchors.right: parent.right; width: 4; height: parent.height; cursorShape: Qt.SizeHorCursor; onPressed: root.startSystemResize(Qt.RightEdge) }
    MouseArea { anchors.bottom: parent.bottom; height: 4; width: parent.width; cursorShape: Qt.SizeVerCursor; onPressed: root.startSystemResize(Qt.BottomEdge) }
    MouseArea { anchors.right: parent.right; anchors.bottom: parent.bottom; width: 12; height: 12; cursorShape: Qt.SizeFDiagCursor; onPressed: root.startSystemResize(Qt.RightEdge | Qt.BottomEdge) }

    SearchPalette { id: palette; browser: root }

    WindowControls {
        browser: root
        anchors.top: parent.top
        anchors.right: parent.right
        anchors.topMargin: 8
        anchors.rightMargin: 8
    }

    LibraryOverlay {
        browser: root
        anchors.fill: parent
        z: 1000
    }

    Shortcut { sequence: "Ctrl+T"; onActivated: palette.show(true) }
    Shortcut { sequence: "Ctrl+L"; onActivated: palette.show(false) }
    Shortcut { sequence: "Ctrl+W"; onActivated: root.closeTab(root.current) }
    Shortcut { sequence: "Ctrl+S"; onActivated: root.pinned = !root.pinned }
    Shortcut { sequence: "Ctrl+,"; onActivated: root.go("kumo://settings", false) }
    Shortcut { sequence: "Ctrl+Tab"; onActivated: root.cycleTab(1) }
    Shortcut { sequence: "Ctrl+Shift+Tab"; onActivated: root.cycleTab(-1) }
    Shortcut { sequence: "Escape"; enabled: root.libraryOpen; onActivated: root.libraryOpen = false }
    Shortcut { sequence: "Alt+Left"; onActivated: if (root.view) root.view.goBack() }
    Shortcut { sequence: "Alt+Right"; onActivated: if (root.view) root.view.goForward() }
    Shortcut { sequences: ["Ctrl+R", "F5"]; onActivated: if (root.view) root.view.reload() }
    Shortcut { sequence: "Ctrl+M"; onActivated: root.showMinimized() }
    Shortcut { sequence: "F11"; onActivated: root.visibility === Window.Maximized ? root.showNormal() : root.showMaximized() }
    Shortcut { sequence: "Ctrl+Q"; onActivated: Qt.quit() }

    // —— Menus contextuels ——
    PageContextMenu {
        id: pageContextMenu
        onBackRequested: if (view) view.goBack()
        onForwardRequested: if (view) view.goForward()
        onReloadRequested: if (view) view.reload()
        onBookmarkToggled: (bookmarked) => {
            if (view) {
                console.log("[Page] Bookmark toggled:", bookmarked, "for", view.url.toString())
            }
        }
        onSavePageRequested: () => {
            if (view) console.log("[Page] Save page:", view.url.toString())
        }
        onSelectAllRequested: () => console.log("[Page] Select all")
        onScreenshotRequested: () => {
            if (view) console.log("[Page] Screenshot:", view.url.toString())
        }
        onInspectRequested: () => {
            if (view) console.log("[Page] Inspect:", view.url.toString())
        }
        onSendToMobileRequested: (device) => {
            if (view) console.log("[Page] Send to mobile:", device, view.url.toString())
        }
    }

    TabContextMenu {
        id: tabContextMenu
        onSplitViewRequested: (tabId) => console.log("[Tab] Split view:", tabId)
        onChangeLabelRequested: (tabId) => console.log("[Tab] Change label:", tabId)
        onPinTabRequested: (tabId) => root.setTabKind(tabId, "pinned")
        onUnpinTabRequested: (tabId) => root.setTabKind(tabId, "normal")
        onMoveTabToEssentialsRequested: (tabId) => root.setTabKind(tabId, "essential")
        onRemoveFromEssentialsRequested: (tabId) => root.setTabKind(tabId, "normal")
        onDuplicateTabRequested: (tabId) => console.log("[Tab] Duplicate:", tabId)
        onMoveTabToSpace: (wsId, tabId) => root.moveTabToWorkspace(tabId, wsId)
        onMoveTabToPosition: (position, tabId) => console.log("[Tab] Move to position:", position, tabId)
        onOpenInContainerRequested: (container, tabId) => console.log("[Tab] Open in container:", container, tabId)
        onCloseTabRequested: (tabId) => {
            const i = root.tabIndexById(tabId)
            if (i >= 0) root.closeTab(i, true)
        }
        onCloseMultipleTabsRequested: (mode, tabId) => console.log("[Tab] Close multiple:", mode, tabId)
        onReopenClosedTabRequested: () => console.log("[Tab] Reopen closed tab")
        onEditPinnedUrlRequested: (tabId) => console.log("[Tab] Edit pinned URL:", tabId)
        onResetPinnedTabRequested: (tabId) => root.resetPinnedTab(tabId)
    }

    /// Ouvre le menu contextuel de page à la position (x, y) du curseur.
    function openPageContextMenu(x, y) {
        pageContextMenu.openAt(x, y)
    }

    /// Ouvre le menu contextuel d'onglet pour l'onglet donné à la position (x, y).
    function openTabContextMenu(tabData, x, y) {
        tabContextMenu.tabData = tabData
        const wsList = []
        const originWs = tabData && tabData.workspaceId ? tabData.workspaceId : activeWorkspaceId
        for (let i = 0; i < workspaceModel.count; i++) {
            const w = workspaceModel.get(i)
            if (w.wsId !== originWs)
                wsList.push({ wsId: w.wsId, name: w.name })
        }
        tabContextMenu.workspaceList = wsList
        tabContextMenu.essentialsCount = root.essentialTabCount
        tabContextMenu.openAt(x, y)
    }

    Component.onCompleted: {
        webProfile = webProfilePrototype.instance()
        pinned = settings.pinned
        showTabs = settings.showTabs
        webTheme.setDark(dark)
        createDefaultWorkspace()
    }
}

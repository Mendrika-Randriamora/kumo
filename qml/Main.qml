import QtQuick
import QtQuick.Window
import QtCore
import QtQuick.Dialogs
import QtWebEngine
import QtTextToSpeech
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
    readonly property var workspaceColorMap: ({
        "violet": dark ? "#2f2638" : "#ece4f6",
        "blue": dark ? "#1f2c3b" : "#dfeaf6",
        "turquoise": dark ? "#1e3535" : "#dceeed",
        "green": dark ? "#213429" : "#e0f0e2",
        "amber": dark ? "#3a2f20" : "#f5ead8",
        "rose": dark ? "#3b242b" : "#f7e1e5",
        "slate": dark ? "#2a2a2e" : "#e4e4e7"
    })
    readonly property color activeSidebarColor: {
        if (currentWorkspace >= 0 && currentWorkspace < workspaceModel.count) {
            const c = String(workspaceModel.get(currentWorkspace).sidebarColor || "")
            if (c !== "") return workspaceColorFor(c)
        }
        return side
    }
    readonly property var workspaceColorChoices: {
        const keys = ["violet", "blue", "turquoise", "green", "amber", "rose", "slate"]
        const labels = ["Violet", "Blue", "Turquoise", "Green", "Amber", "Rose", "Slate"]
        const out = [{ value: "", color: side, label: "Default" }]
        for (let i = 0; i < keys.length; i++)
            out.push({ value: keys[i], color: workspaceColorMap[keys[i]], label: labels[i] })
        return out
    }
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
    property int slideFromIndex: -1
    property int slideToIndex: -1
    property bool libraryActive: false
    property string libraryReturnWorkspaceId: ""
    property string libraryReturnTabId: ""
    property var pageMenuData: ({})
    property var pageMenuTab: null
    property var pendingDownload: null
    property int downloadSeq: 0
    property var activeDownloadInfo: null
    property var downloadRequests: ({})
    // Current media (sidebar control bar)
    property string mediaTabId: ""
    property bool mediaAvailable: false
    property bool mediaPlaying: false
    property bool mediaMuted: false
    property bool mediaCanNext: false
    property bool mediaCanPrev: false
    property string mediaTitle: ""
    property string mediaSourceUrl: ""
    property string mediaSourceIcon: ""
    property string mediaSourceTitle: ""
    property var externalWindows: []
    property var devToolsWindows: []
    property var privateProfile: null
    property bool speechActive: false
    property string toastText: ""
    property bool splashVisible: true
    readonly property alias tabs: tabModel
    readonly property alias workspaces: workspaceModel
    readonly property alias tabFolders: folderModel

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
            title: title || "New tab",
            icon: "",
            audible: false,
            url: u,
            kind: k,
            pinnedUrl: k === "normal" ? "" : u,
            workspaceId: w,
            folderId: ""
        })
        updateTabCounts()
        return tabModel.count - 1
    }
    function newTab(url) {
        if (isLibraryUrl(url)) {
            openLibrary()
            return
        }
        const i = addTab(url, "normal", "New tab")
        current = i
        sync()
    }
    /// Initial workspace: 6 Essentials + 1 pinned tab (home page).
    function createDefaultWorkspace() {
        workspaceModel.append({ wsId: "ws_personal", name: "Personal", sidebarColor: "" })
        currentWorkspace = 0
        activeWorkspaceId = "ws_personal"
        const defaults = (typeof bookmarks !== "undefined" && bookmarks) ? bookmarks : []
        const essentials = defaults.slice(0, 6)
        for (let i = 0; i < essentials.length; i++) {
            const b = essentials[i]
            addTab(b.url || "", "essential", b.title || "Essentials")
        }
        const pinnedIndex = addTab(settings.homePage, "pinned", "Home")
        current = pinnedIndex
        updateTabCounts()
        sync()
    }
    function workspaceColorFor(sidebarColor) {
        const key = String(sidebarColor || "")
        if (key === "") return side
        const palette = workspaceColorMap
        if (Object.prototype.hasOwnProperty.call(palette, key))
            return palette[key]
        return key
    }
    function workspaceColor(index) {
        if (index < 0 || index >= workspaceModel.count) return side
        return workspaceColorFor(workspaceModel.get(index).sidebarColor)
    }
    function nextWorkspaceName() {
        return "Workspace " + (workspaceSeq + 1)
    }
    function initialWorkspaceColor() {
        if (currentWorkspace >= 0 && currentWorkspace < workspaceModel.count)
            return String(workspaceModel.get(currentWorkspace).sidebarColor || "")
        return ""
    }
    function openWorkspaceDialog() {
        workspaceDialog.openForNew()
    }
    /// Opens the creation dialog, or creates directly if a name is provided.
    function addWorkspace(name, sidebarColor) {
        if (typeof name === "string" && name.trim() !== "")
            return createWorkspace(name, sidebarColor)
        openWorkspaceDialog()
        return -1
    }
    /// Creates a workspace with the chosen name and sidebar color.
    function createWorkspace(name, sidebarColor) {
        const n = String(name || "").trim()
        if (n === "") return -1
        const id = "ws_" + Date.now() + "_" + workspaceModel.count
        const index = workspaceModel.count
        workspaceSeq++
        workspaceModel.append({
            wsId: id,
            name: n,
            sidebarColor: String(sidebarColor || "")
        })
        const pinnedIndex = addTab(settings.homePage, "pinned", "Home", id)
        const pinnedId = tabModel.get(pinnedIndex).id
        // From the Library, creating a workspace does not leave the view.
        if (!libraryActive)
            activateWorkspace(index, pinnedId)
        return index
    }
    function isLibraryUrl(u) {
        return /^kumo:\/\/library\/?(?:[?#].*)?$/i.test(String(u || ""))
    }
    function folderIndexById(folderId) {
        for (let i = 0; i < folderModel.count; i++)
            if (folderModel.get(i).folderId === folderId) return i
        return -1
    }
    function folderName(folderId) {
        const i = folderIndexById(folderId)
        return i >= 0 ? folderModel.get(i).name : ""
    }
    function folderTabCount(folderId) {
        let n = 0
        for (let i = 0; i < tabModel.count; i++)
            if (tabModel.get(i).folderId === folderId) n++
        return n
    }
    function folderCountForWorkspace(wsId) {
        let n = 0
        for (let i = 0; i < folderModel.count; i++)
            if (folderModel.get(i).workspaceId === wsId) n++
        return n
    }
    function openNewFolderDialog(workspaceId, tabId) {
        folderDialog.openForCreate(workspaceId || activeWorkspaceId, tabId || "")
    }
    function openRenameFolderDialog(folderId) {
        const i = folderIndexById(folderId)
        if (i < 0) return
        folderDialog.openForRename(folderId, folderModel.get(i).name)
    }
    /// Creates a folder in a workspace, optionally moving a tab into it.
    function createFolder(name, workspaceId, tabId) {
        const n = String(name || "").trim()
        const wsId = workspaceId || activeWorkspaceId
        if (n === "" || workspaceIndexById(wsId) < 0) return ""
        const id = "folder_" + Date.now() + "_" + folderModel.count
        folderModel.append({
            folderId: id,
            name: n,
            workspaceId: wsId,
            expanded: false
        })
        if (tabId) addTabToFolder(tabId, id)
        updateTabCounts()
        return id
    }
    function renameFolder(folderId, name) {
        const i = folderIndexById(folderId)
        const n = String(name || "").trim()
        if (i < 0 || n === "") return
        folderModel.setProperty(i, "name", n)
    }
    function toggleFolder(folderId) {
        const i = folderIndexById(folderId)
        if (i < 0) return
        folderModel.setProperty(i, "expanded", !folderModel.get(i).expanded)
    }
    /// Removes a folder; its tabs become regular tabs again.
    function deleteFolder(folderId) {
        const i = folderIndexById(folderId)
        if (i < 0) return
        for (let t = 0; t < tabModel.count; t++)
            if (tabModel.get(t).folderId === folderId)
                tabModel.setProperty(t, "folderId", "")
        folderModel.remove(i)
        updateTabCounts()
    }
    function addTabToFolder(tabId, folderId) {
        const ti = tabIndexById(tabId)
        const fi = folderIndexById(folderId)
        if (ti < 0 || fi < 0) return
        const tab = tabModel.get(ti)
        const folder = folderModel.get(fi)
        if (tab.workspaceId !== folder.workspaceId) return
        if ((tab.kind || "normal") !== "normal") {
            tabModel.setProperty(ti, "kind", "normal")
            tabModel.setProperty(ti, "pinnedUrl", "")
        }
        tabModel.setProperty(ti, "folderId", folderId)
        if (!folder.expanded)
            folderModel.setProperty(fi, "expanded", true)
        updateTabCounts()
    }
    function removeTabFromFolder(tabId) {
        const ti = tabIndexById(tabId)
        if (ti < 0) return
        tabModel.setProperty(ti, "folderId", "")
        updateTabCounts()
    }
    /// Shows the Library full screen, outside the workspace.
    function openLibrary() {
        if (!libraryActive) {
            libraryReturnWorkspaceId = activeWorkspaceId
            libraryReturnTabId = current >= 0 && current < tabModel.count
                ? String(tabModel.get(current).id) : ""
            hovered = false
            libraryView.showSpaces()
        }
        libraryActive = true
    }
    /// Opens settings in the Library without leaving this view.
    function openSettings() {
        openLibrary()
        libraryView.showSettings()
    }
    /// Returns to the active workspace before opening the Library.
    function returnToWorkspace() {
        if (!libraryActive) return
        libraryActive = false
        let index = workspaceIndexById(libraryReturnWorkspaceId)
        if (index < 0) {
            if (currentWorkspace >= 0 && currentWorkspace < workspaceModel.count)
                return
            index = 0
        }
        if (workspaceModel.count === 0) return
        let tabId = libraryReturnTabId
        if (tabId !== "" && tabIndexById(tabId) < 0)
            tabId = ""
        activateWorkspace(index, tabId)
    }
    function openSearchPalette(forNewTab) {
        palette.show(!!forNewTab)
    }
    function renameWorkspace(index, name) {
        if (index < 0 || index >= workspaceModel.count) return
        const n = String(name || "").trim()
        if (n === "") return
        workspaceModel.setProperty(index, "name", n)
    }
    /// Switches to a workspace while remembering each one's active tab.
    function activateWorkspace(index, tabId) {
        if (index < 0 || index >= workspaceModel.count) return
        const fromWorkspace = currentWorkspace
        const fromTab = current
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
            target = addTab("", "normal", "New tab", activeWorkspaceId)
        current = target
        updateTabCounts()
        sync()
        if (!libraryActive && fromTab >= 0 && fromTab !== target
                && fromWorkspace >= 0 && fromWorkspace !== index)
            animateWorkspaceSwitch(fromTab, target, index > fromWorkspace ? 1 : -1)
    }
    function switchWorkspace(index) {
        activateWorkspace(index)
    }
    function animateWorkspaceSwitch(fromIndex, toIndex, direction) {
        finishWorkspaceSlide()
        if (fromIndex < 0 || toIndex < 0 || fromIndex === toIndex) return
        const fromView = views.itemAt(fromIndex)
        const toView = views.itemAt(toIndex)
        const w = workspaceContent.width
        if (!fromView || !toView || w <= 0) return
        slideFromIndex = fromIndex
        slideToIndex = toIndex
        fromView.slideOffset = 0
        toView.slideOffset = direction > 0 ? w : -w
        slideOutAnim.target = fromView
        slideOutAnim.from = 0
        slideOutAnim.to = direction > 0 ? -w : w
        slideInAnim.target = toView
        slideInAnim.from = toView.slideOffset
        slideInAnim.to = 0
        workspaceSlideAnim.restart()
    }
    function finishWorkspaceSlide() {
        workspaceSlideAnim.stop()
        if (slideToIndex >= 0) {
            const toView = views.itemAt(slideToIndex)
            if (toView) toView.slideOffset = 0
        }
        if (slideFromIndex >= 0) {
            const fromView = views.itemAt(slideFromIndex)
            if (fromView) fromView.slideOffset = 0
        }
        slideFromIndex = -1
        slideToIndex = -1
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
        for (let i = folderModel.count - 1; i >= 0; i--) {
            if (folderModel.get(i).workspaceId === wsId)
                folderModel.remove(i)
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
        tabModel.setProperty(i, "folderId", "")
        if (wasCurrent) {
            let target = -1
            for (let k = 0; k < tabModel.count; k++) {
                if (tabModel.get(k).workspaceId === activeWorkspaceId) { target = k; break }
            }
            if (target < 0)
                target = addTab("", "normal", "New tab", activeWorkspaceId)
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
        libraryActive = false
    }
    /// Opens a workspace from the Library (double-click on its card).
    function openWorkspace(index) {
        if (index < 0 || index >= workspaceModel.count) return
        activateWorkspace(index)
        libraryActive = false
    }
    /// Reorders workspaces (drag and drop from the Library).
    function moveWorkspace(from, to) {
        if (from < 0 || from >= workspaceModel.count) return
        if (to < 0 || to >= workspaceModel.count) return
        if (from === to) return
        const activeId = activeWorkspaceId
        workspaceModel.move(from, to, 1)
        const activeIndex = workspaceIndexById(activeId)
        if (activeIndex >= 0)
            currentWorkspace = activeIndex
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
    /// Changes a tab's state: "normal", "pinned" or "essential".
    function setTabKind(tabId, kind) {
        const i = tabIndexById(tabId)
        if (i < 0) return
        const t = tabModel.get(i)
        const prev = t.kind || "normal"
        if (prev === kind) return
        if (kind === "normal") {
            tabModel.setProperty(i, "pinnedUrl", "")
        } else {
            tabModel.setProperty(i, "folderId", "")
            if (prev === "normal" || !t.pinnedUrl)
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
        // Pinned/essential tabs cannot be closed by shortcut
        if (!force && kind !== "normal") return
        const closingItem = views.itemAt(i)
        if (closingItem) closeDevToolsForTab(closingItem)
        const wasMediaTab = closing.id === root.mediaTabId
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
                target = addTab("", "normal", "New tab", activeWorkspaceId)
                palette.show(true)
            }
            current = target
        }
        if (wasMediaTab) {
            root.clearMediaState()
            mediaCommandTimer.restart()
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
        const target = resolve(text)
        if (isLibraryUrl(target)) {
            openLibrary()
            return
        }
        if (libraryActive)
            libraryActive = false
        if (inNewTab || !view) newTab(target)
        else view.url = target
    }

    ListModel { id: tabModel }
    ListModel { id: workspaceModel }
    ListModel { id: folderModel }
    ListModel { id: historyModel }
    ListModel { id: downloadModel }
    readonly property alias history: historyModel
    readonly property alias downloads: downloadModel
    property var webProfile: null
    WebEngineProfilePrototype { id: webProfilePrototype; storageName: "kumo" }
    WebEngineProfilePrototype { id: privateProfilePrototype }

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

    ParallelAnimation {
        id: workspaceSlideAnim
        NumberAnimation { id: slideOutAnim; property: "slideOffset"; duration: 260; easing.type: Easing.OutCubic }
        NumberAnimation { id: slideInAnim; property: "slideOffset"; duration: 260; easing.type: Easing.OutCubic }
        onFinished: root.finishWorkspaceSlide()
    }

    Item {
        id: workspaceContent
        anchors.fill: parent
        anchors.leftMargin: root.pinned ? sidebar.width : 0
        visible: !root.libraryActive
        clip: true
        Repeater {
            id: views
            model: tabModel
            onItemAdded: root.sync()
            onItemRemoved: root.sync()
            delegate: BrowserTab {
                required property int index
                required property string startUrl
                anchors.fill: parent
                visible: index === root.current || index === root.slideFromIndex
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
                onAudibleChanged: {
                    tabModel.setProperty(index, "audible", audible)
                    if (audible) {
                        root.mediaTabId = tabModel.get(index).id
                        mediaCommandTimer.restart()
                    }
                }
                onNewWindowRequested: request => {
                    root.newTab("")
                    const v = views.itemAt(root.current)
                    if (v) v.openRequest(request)
                }
                onWindowCloseRequested: root.closeTab(index)
                onPdfPrintingFinished: (filePath, success) => {
                    if (success)
                        root.notify("PDF saved: " + root.localPathFromUrl(filePath))
                    else
                        root.notify("PDF export failed.")
                }
            }
        }
    }

    // Hover zone on the left edge
    Item {
        width: 6; height: parent.height
        visible: !root.libraryActive
        HoverHandler { id: edge; onHoveredChanged: root.updateHover() }
    }
    Sidebar {
        id: sidebar
        browser: root
        height: parent.height
        visible: !root.libraryActive
        x: root.pinned || root.hovered ? 0 : -width
        Behavior on x { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
        onPointerChanged: root.updateHover()
        onNewTabRequested: palette.show(true)
        onLibraryRequested: root.openLibrary()
    }
    Timer { id: hideTimer; interval: 350; onTriggered: root.hovered = false }
    function updateHover() {
        if (root.libraryActive) {
            hideTimer.stop()
            hovered = false
            return
        }
        if (edge.hovered || sidebar.pointer) { hideTimer.stop(); hovered = true }
        else hideTimer.restart()
    }

    // Resizing (right, bottom, corner)
    MouseArea { z: 500; anchors.right: parent.right; width: 4; height: parent.height; cursorShape: Qt.SizeHorCursor; onPressed: root.startSystemResize(Qt.RightEdge) }
    MouseArea { z: 500; anchors.bottom: parent.bottom; height: 4; width: parent.width; cursorShape: Qt.SizeVerCursor; onPressed: root.startSystemResize(Qt.BottomEdge) }
    MouseArea { z: 500; anchors.right: parent.right; anchors.bottom: parent.bottom; width: 12; height: 12; cursorShape: Qt.SizeFDiagCursor; onPressed: root.startSystemResize(Qt.RightEdge | Qt.BottomEdge) }

    LibraryView {
        id: libraryView
        anchors.fill: parent
        visible: root.libraryActive
        z: 20
        browser: root
    }

    SearchPalette { id: palette; browser: root }

    WorkspaceDialog {
        id: workspaceDialog
        browser: root
    }

    TabFolderDialog {
        id: folderDialog
        browser: root
    }

    WindowControls {
        browser: root
        z: 600
        anchors.top: parent.top
        anchors.right: parent.right
        anchors.topMargin: 8
        anchors.rightMargin: 8
    }

    // Splash screen: centered logo only, background adapted to theme.
    Rectangle {
        id: splash
        anchors.fill: parent
        z: 5000
        visible: opacity > 0
        opacity: root.splashVisible ? 1 : 0
        color: root.dark ? root.side : "#ffffff"
        Behavior on opacity { NumberAnimation { duration: 380; easing.type: Easing.InOutQuad } }

        // Blocks interaction with the interface during splash.
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
            hoverEnabled: true
            onWheel: (wheel) => wheel.accepted = true
        }

        Image {
            anchors.centerIn: parent
            width: Math.min(260, root.width * 0.32)
            height: width * 409 / 688
            source: Qt.resolvedUrl(root.dark ? "../assets/kumo-white.svg" : "../assets/kumo-dark.svg")
            sourceSize: Qt.size(Math.round(width * 2), Math.round(height * 2))
            fillMode: Image.PreserveAspectFit
            smooth: true
            asynchronous: false
        }
    }

    Timer {
        interval: 1500
        running: true
        onTriggered: root.splashVisible = false
    }

    Shortcut { sequence: "Ctrl+T"; onActivated: palette.show(true) }
    Shortcut { sequence: "Ctrl+L"; onActivated: palette.show(false) }
    Shortcut { sequence: "Ctrl+W"; onActivated: root.closeTab(root.current) }
    Shortcut { sequence: "Ctrl+S"; onActivated: root.pinned = !root.pinned }
    Shortcut { sequence: "Ctrl+,"; onActivated: root.openSettings() }
    Shortcut { sequence: "Ctrl+Tab"; onActivated: root.cycleTab(1) }
    Shortcut { sequence: "Ctrl+Shift+Tab"; onActivated: root.cycleTab(-1) }
    Shortcut { sequence: "Alt+Left"; onActivated: if (root.view) root.view.goBack() }
    Shortcut { sequence: "Alt+Right"; onActivated: if (root.view) root.view.goForward() }
    Shortcut { sequences: ["Ctrl+R", "F5"]; onActivated: if (root.view) root.view.reload() }
    Shortcut { sequence: "Ctrl+M"; onActivated: root.showMinimized() }
    Shortcut { sequence: "F11"; onActivated: root.visibility === Window.Maximized ? root.showNormal() : root.showMaximized() }
    Shortcut { sequence: "Ctrl+Q"; onActivated: Qt.quit() }

    // —— Context menus ——
    PageContextMenu {
        id: pageContextMenu
        onBackRequested: root.pageGoBack()
        onForwardRequested: root.pageGoForward()
        onReloadRequested: root.pageReload()
        onSavePageRequested: root.askSavePage()
        onPrintPageRequested: root.askPrintPage()
        onCastRequested: root.notify("Cast: no compatible device detected.")
        onTranslateRequested: (targetCode) => root.translatePage(targetCode)
        onViewSourceRequested: root.viewPageSource()
        onInspectRequested: root.openDevTools()

        onCopySelectionRequested: root.copyText(pageContextMenu.selectedText)
        onSearchSelectionRequested: (text) => root.searchSelection(text)
        onReadAloudRequested: (text) => root.readAloud(text)
        onCopySelectionLinkRequested: (text) => root.copySelectionLink(text)

        onOpenLinkInNewTabRequested: (url) => root.openUrlInNewTab(url)
        onOpenLinkInNewWindowRequested: (url) => root.openExternalWindow(url, false)
        onOpenLinkInPrivateWindowRequested: (url) => root.openExternalWindow(url, true)
        onCopyLinkUrlRequested: (url) => root.copyWithNotice(url, "Link address copied.")
        onSaveLinkRequested: (url) => root.askSaveLink(url)

        onOpenImageInNewTabRequested: (url) => root.openUrlInNewTab(url)
        onSaveImageRequested: (url) => root.askSaveImage(url)
        onCopyImageRequested: root.pageWebAction(WebEngineView.CopyImageToClipboard)
        onCopyImageUrlRequested: (url) => root.copyWithNotice(url, "Image address copied.")
        onSearchImageRequested: (url) => root.searchImage(url)

        onToggleMediaPlayRequested: root.pageWebAction(WebEngineView.ToggleMediaPlayPause)
        onToggleMediaMuteRequested: root.pageWebAction(WebEngineView.ToggleMediaMute)
        onToggleMediaLoopRequested: root.pageWebAction(WebEngineView.ToggleMediaLoop)
        onToggleMediaControlsRequested: root.pageWebAction(WebEngineView.ToggleMediaControls)
        onTogglePictureInPictureRequested: (url) => root.togglePictureInPicture(url)
        onSaveMediaRequested: (url) => root.askSaveMedia(url)
        onCopyMediaUrlRequested: (url) => root.copyWithNotice(url, "Media address copied.")

        onUndoRequested: root.pageWebAction(WebEngineView.Undo)
        onRedoRequested: root.pageWebAction(WebEngineView.Redo)
        onCutRequested: root.pageWebAction(WebEngineView.Cut)
        onCopyRequested: root.pageWebAction(WebEngineView.Copy)
        onPasteRequested: root.pageWebAction(WebEngineView.Paste)
        onDeleteRequested: root.pageDeleteSelection()
        onSelectAllRequested: root.pageWebAction(WebEngineView.SelectAll)

        // Compatibility with legacy signals
        onBookmarkToggled: (bookmarked) => {
            if (root.view)
                console.log("[Page] Bookmark toggled:", bookmarked, "for", root.view.url.toString())
        }
        onScreenshotRequested: () => {
            if (root.view)
                console.log("[Page] Screenshot:", root.view.url.toString())
        }
        onSendToMobileRequested: (device) => {
            if (root.view)
                console.log("[Page] Send to mobile:", device, root.view.url.toString())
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
        onMoveTabToFolderRequested: (tabId, folderId) => root.addTabToFolder(tabId, folderId)
        onRemoveFromFolderRequested: (tabId) => root.removeTabFromFolder(tabId)
        onNewFolderForTabRequested: (tabId) => {
            const i = root.tabIndexById(tabId)
            if (i >= 0)
                root.openNewFolderDialog(root.tabs.get(i).workspaceId, tabId)
        }
    }

    FolderContextMenu {
        id: folderContextMenu
        onRenameRequested: (folderId) => root.openRenameFolderDialog(folderId)
        onDeleteRequested: (folderId) => root.deleteFolder(folderId)
    }

    /// Opens the page context menu at cursor position (x, y).
    function openPageContextMenu(x, y, data, sourceTab) {
        const tab = sourceTab || view
        pageMenuTab = tab
        const base = data || ({})
        const enriched = Object.assign({}, base, {
            pageUrl: base.pageUrl || (tab ? tab.url.toString() : ""),
            pageLanguage: base.pageLanguage !== undefined ? base.pageLanguage : (tab ? tab.pageLanguage : ""),
            searchEngineName: settings.searchEngineLabel(),
            canGoBack: base.canGoBack !== undefined ? base.canGoBack : (tab ? tab.canGoBack : false),
            canGoForward: base.canGoForward !== undefined ? base.canGoForward : (tab ? tab.canGoForward : false)
        })
        pageMenuData = enriched
        pageContextMenu.speechActive = root.speechActive
        pageContextMenu.data = enriched
        pageContextMenu.openAt(x, y)
    }

    /// Updates the language displayed in the menu if detection arrives after opening.
    function updatePageMenuLanguage(tab, language) {
        if (pageMenuTab !== tab || !pageContextMenu.visible || !pageMenuData)
            return
        if (String(pageMenuData.pageLanguage || "") === String(language || ""))
            return
        const updated = Object.assign({}, pageMenuData, { pageLanguage: language })
        pageMenuData = updated
        pageContextMenu.data = updated
    }

    // —— Page context menu actions ——
    function pageTarget() {
        return pageMenuTab ? pageMenuTab : view
    }
    function pageGoBack() {
        const tab = pageTarget()
        if (tab) tab.goBack()
    }
    function pageGoForward() {
        const tab = pageTarget()
        if (tab) tab.goForward()
    }
    function pageReload() {
        const tab = pageTarget()
        if (tab) tab.reload()
    }
    function pageWebAction(action) {
        const tab = pageTarget()
        if (tab) tab.triggerWebAction(action)
    }
    function pageDeleteSelection() {
        const tab = pageTarget()
        if (tab) tab.deleteSelection()
    }

    function copyText(value) {
        const text = String(value || "")
        if (text === "") return
        if (typeof clipboardBridge !== "undefined" && clipboardBridge && typeof clipboardBridge.copyText === "function") {
            clipboardBridge.copyText(text)
            return
        }
        clipboardHelper.text = text
        clipboardHelper.selectAll()
        clipboardHelper.copy()
    }
    function copyWithNotice(value, message) {
        const text = String(value || "")
        if (text === "") return
        copyText(text)
        if (message) notify(message)
    }
    function notify(message) {
        if (message && message !== "")
            toast.showMessage(message)
    }

    function searchSelection(text) {
        const q = String(text || "").trim()
        if (q === "") return
        newTab(settings.searchUrl(q))
    }
    function searchImage(url) {
        const u = String(url || "")
        if (u === "") return
        newTab("https://lens.google.com/uploadbyurl?url=" + encodeURIComponent(u))
    }
    function copySelectionLink(text) {
        const tab = pageTarget()
        const data = pageMenuData || ({})
        let base = String(data.pageUrl || (tab ? tab.url.toString() : ""))
        if (base === "") return
        const hash = base.indexOf("#")
        if (hash >= 0) base = base.slice(0, hash)
        const clean = String(text || "").trim().replace(/\s+/g, " ")
        if (clean === "") return
        copyText(base + "#:~:text=" + encodeURIComponent(clean))
        notify("Link to selection copied.")
    }
    function readAloud(text) {
        const t = String(text || "").trim()
        if (t === "") return
        if (root.speechActive) {
            speech.stop()
            return
        }
        if (typeof speech.availableEngines === "function" && speech.availableEngines().length === 0) {
            notify("Text-to-speech unavailable.")
            return
        }
        try {
            speech.stop()
            speech.say(t)
            notify("Reading aloud…")
        } catch (e) {
            notify("Text-to-speech unavailable.")
        }
    }
    function translatePage(targetCode) {
        const tab = pageTarget()
        const data = pageMenuData || ({})
        const pageUrl = String(data.pageUrl || (tab ? tab.url.toString() : ""))
        if (pageUrl === "") return
        const tl = targetCode === "en" ? "en" : "fr"
        newTab("https://translate.google.com/translate?hl=en&sl=auto&tl=" + tl + "&u=" + encodeURIComponent(pageUrl))
    }
    function viewPageSource() {
        const tab = pageTarget()
        const data = pageMenuData || ({})
        let pageUrl = String(data.pageUrl || (tab ? tab.url.toString() : ""))
        if (pageUrl === "") return
        if (!/^view-source:/i.test(pageUrl))
            pageUrl = "view-source:" + pageUrl
        newTab(pageUrl)
    }
    function openUrlInNewTab(url) {
        const u = String(url || "")
        if (u !== "") newTab(u)
    }
    function togglePictureInPicture(mediaUrl) {
        const tab = pageTarget()
        if (!tab) return
        tab.togglePictureInPicture(mediaUrl, function(result) {
            if (result === "no-video")
                root.notify("No video available for Picture-in-Picture.")
            else if (result === "unsupported")
                root.notify("Picture-in-Picture not supported by this player.")
            else if (result === "rejected")
                root.notify("Picture-in-Picture unavailable for this video.")
        })
    }

    function isMediaPageUrl(url) {
        return /^(?:https?:\/\/(?:(?:www|m|music)\.)?youtube\.com\/(?:watch|shorts|live|embed)|https?:\/\/youtu\.be\/)/i.test(String(url || ""))
    }
    function mediaStateScript() {
        return "(function(){"
            + "var vs=Array.prototype.slice.call(document.querySelectorAll('video,audio'));"
            + "function pick(){var i;for(i=0;i<vs.length;i++){if(!vs[i].paused&&!vs[i].ended)return vs[i];}for(i=0;i<vs.length;i++){if(vs[i].currentTime>0)return vs[i];}return vs.length?vs[0]:null;}"
            + "var v=pick();if(!v)return JSON.stringify({has:false});"
            + "function on(b){return !!b&&!b.disabled&&b.getAttribute('aria-disabled')!=='true';}"
            + "var n=document.querySelector('.ytp-next-button');"
            + "var p=document.querySelector('.ytp-prev-button');"
            + "var t='';"
            + "var m=document.querySelector('meta[name=\"title\"]');"
            + "if(m)t=m.getAttribute('content')||'';"
            + "if(!t){var h=document.querySelector('h1.ytd-watch-metadata yt-formatted-string, h1.title yt-formatted-string');if(h)t=(h.textContent||'').trim();}"
            + "if(!t)t=document.title||'';"
            + "return JSON.stringify({has:true,paused:!!v.paused,ended:!!v.ended,muted:!!v.muted||Number(v.volume)===0,title:t,canNext:on(n),canPrev:on(p)});"
            + "})()"
    }
    function mediaCommandScript(action) {
        const find = "function pick(){var i;for(i=0;i<vs.length;i++){if(!vs[i].paused&&!vs[i].ended)return vs[i];}for(i=0;i<vs.length;i++){if(vs[i].currentTime>0)return vs[i];}return vs.length?vs[0]:null;}"
        if (action === "toggle") {
            return "(function(){"
                + "var vs=Array.prototype.slice.call(document.querySelectorAll('video,audio'));"
                + find
                + "var v=pick();if(!v)return 'none';"
                + "if(v.paused||v.ended){if(v.ended){try{v.currentTime=0}catch(e){}}try{var p=v.play();if(p&&p.catch)p.catch(function(){});}catch(e){return 'error';}}else{v.pause();}"
                + "return 'ok';"
                + "})()"
        }
        if (action === "next") {
            return "(function(){var b=document.querySelector('.ytp-next-button');if(!b)return 'none';b.click();return 'ok';})()"
        }
        if (action === "prev") {
            return "(function(){"
                + "var b=document.querySelector('.ytp-prev-button');"
                + "if(b&&!b.disabled&&b.getAttribute('aria-disabled')!=='true'){b.click();return 'ok';}"
                + "var vs=Array.prototype.slice.call(document.querySelectorAll('video,audio'));"
                + find
                + "var v=pick();if(v&&v.currentTime>2){v.currentTime=0;return 'restart';}"
                + "return 'none';"
                + "})()"
        }
        if (action === "mute") {
            return "(function(){"
                + "var b=document.querySelector('.ytp-mute-button');"
                + "if(b){b.click();return 'ok';}"
                + "var vs=Array.prototype.slice.call(document.querySelectorAll('video,audio'));"
                + find
                + "var v=pick();if(!v)return 'none';v.muted=!v.muted;return 'ok';"
                + "})()"
        }
        return "(function(){return 'none';})()"
    }
    function mediaCandidateTabId() {
        for (let i = 0; i < tabModel.count; i++) {
            const t = tabModel.get(i)
            if (t.audible === true) return String(t.id)
        }
        if (current >= 0 && current < tabModel.count) {
            const ct = tabModel.get(current)
            if (ct && root.isMediaPageUrl(ct.url || ct.startUrl || ""))
                return String(ct.id)
        }
        return ""
    }
    function clearMediaState() {
        mediaAvailable = false
        mediaPlaying = false
        mediaMuted = false
        mediaCanNext = false
        mediaCanPrev = false
        mediaTitle = ""
        mediaSourceUrl = ""
        mediaSourceIcon = ""
        mediaSourceTitle = ""
        mediaTabId = ""
    }
    function refreshMediaState() {
        let id = mediaTabId
        if (id === "") {
            id = mediaCandidateTabId()
            if (id === "") {
                if (mediaAvailable || mediaTabId !== "" || mediaSourceUrl !== "")
                    clearMediaState()
                return
            }
            mediaTabId = id
        }
        const index = tabIndexById(id)
        if (index < 0) {
            if (id === mediaTabId) clearMediaState()
            return
        }
        const tabView = views.itemAt(index)
        if (!tabView || tabView.showingInternal) {
            if (id === mediaTabId) clearMediaState()
            return
        }
        const entry = tabModel.get(index)
        mediaSourceUrl = entry.url || entry.startUrl || ""
        mediaSourceIcon = entry.icon || ""
        mediaSourceTitle = entry.title || ""
        tabView.runJavaScript(mediaStateScript(), function(result) {
            if (id !== mediaTabId) return
            let st = null
            try { st = JSON.parse(String(result || "")) } catch (e) { st = null }
            if (!st || !st.has) {
                root.clearMediaState()
                return
            }
            mediaAvailable = true
            mediaPlaying = !st.paused && !st.ended
            mediaMuted = !!st.muted
            mediaTitle = String(st.title || "")
            mediaCanNext = !!st.canNext
            mediaCanPrev = !!st.canPrev
        })
    }
    function mediaAction(action) {
        const index = tabIndexById(mediaTabId)
        const tabView = index >= 0 ? views.itemAt(index) : null
        if (!tabView || tabView.showingInternal) return
        tabView.runJavaScript(mediaCommandScript(action))
        mediaCommandTimer.restart()
    }
    /// Shows the tab playing the current media (leaves the Library if needed).
    function openMediaTab() {
        const index = tabIndexById(mediaTabId)
        if (index < 0) return
        if (libraryActive) libraryActive = false
        const wsIndex = workspaceIndexById(tabModel.get(index).workspaceId)
        if (wsIndex >= 0)
            activateWorkspace(wsIndex, mediaTabId)
        else {
            current = index
            sync()
        }
    }

    function createExternalWindow(url, isPrivate) {
        const comp = Qt.createComponent("ExternalWindow.qml")
        if (!comp || comp.status === Component.Error) {
            if (comp) console.log("[Window] error:", comp.errorString())
            notify("Unable to open a new window.")
            return null
        }
        const w = comp.createObject(root, {
            browser: root,
            webProfileRef: isPrivate ? privateProfile : webProfile,
            privateWindow: !!isPrivate,
            initialUrl: String(url || "")
        })
        if (!w) {
            notify("Unable to open a new window.")
            return null
        }
        externalWindows = externalWindows.concat([w])
        return w
    }
    function openExternalWindow(url, isPrivate) {
        return createExternalWindow(url, isPrivate)
    }
    function forgetExternalWindow(win) {
        externalWindows = externalWindows.filter(w => w !== win)
    }

    function openDevTools() {
        const tab = pageTarget()
        if (!tab) return
        for (let i = 0; i < devToolsWindows.length; i++) {
            const existing = devToolsWindows[i]
            if (existing && existing.inspectedTab === tab) {
                existing.show()
                existing.raise()
                existing.requestActivate()
                return
            }
        }
        const comp = Qt.createComponent("DevToolsWindow.qml")
        if (!comp || comp.status === Component.Error) {
            if (comp) console.log("[DevTools] error:", comp.errorString())
            notify("Unable to open developer tools.")
            return
        }
        const w = comp.createObject(root, {
            browser: root,
            inspectedTab: tab,
            targetView: tab.webView
        })
        if (!w) {
            notify("Unable to open developer tools.")
            return
        }
        devToolsWindows = devToolsWindows.concat([w])
    }
    function forgetDevToolsWindow(win) {
        devToolsWindows = devToolsWindows.filter(w => w !== win)
    }
    function closeDevToolsForTab(tab) {
        if (!tab) return
        for (let i = devToolsWindows.length - 1; i >= 0; i--) {
            const w = devToolsWindows[i]
            if (w && w.inspectedTab === tab) {
                try { w.close() } catch (e) {}
            }
        }
    }

    function defaultDownloadDir() {
        const dir = StandardPaths.writableLocation(StandardPaths.DownloadLocation)
        return dir || StandardPaths.writableLocation(StandardPaths.HomeLocation) || ""
    }
    function defaultFolderUrl() {
        return pathToFileUrl(defaultDownloadDir())
    }
    function pathToFileUrl(path) {
        let p = String(path || "")
        if (p === "") return ""
        if (/^[a-z]+:\/\//i.test(p)) return p
        if (p.charAt(0) !== "/") p = "/" + p
        const encoded = p.split("/").map((seg, i) => i === 0 ? "" : encodeURIComponent(seg)).join("/")
        return "file://" + encoded
    }
    function localPathFromUrl(fileUrl) {
        let s = String(fileUrl || "")
        if (s.startsWith("file://")) {
            s = s.slice(7)
            try { s = decodeURIComponent(s) } catch (e) {}
        }
        return s
    }
    function splitPath(path) {
        const p = String(path || "")
        const i = p.lastIndexOf("/")
        if (i < 0) return { dir: "", name: p }
        return { dir: p.slice(0, i), name: p.slice(i + 1) }
    }
    function safeName(text, fallback) {
        let s = String(text || "").replace(/[\\/:*?"<>|]+/g, "_").replace(/\s+/g, " ").trim()
        if (s === "") s = fallback || "page"
        if (s.length > 80) s = s.slice(0, 80)
        return s
    }
    function suggestedNameFromUrl(url, fallback, fallbackExt) {
        let s = String(url || "").split("#")[0].split("?")[0]
        let base = ""
        if (!/^data:/i.test(s)) {
            const slash = s.lastIndexOf("/")
            base = slash >= 0 ? s.slice(slash + 1) : s
            try { base = decodeURIComponent(base) } catch (e) {}
            base = base.replace(/[\\/:*?"<>|]+/g, "_").trim()
        }
        if (base === "" || base === "." || base === "..")
            base = fallback || "file"
        if (fallbackExt && !/\.[a-z0-9]{1,8}$/i.test(base))
            base += "." + fallbackExt
        return base
    }
    function extensionOf(name, fallback) {
        const m = /\.([a-z0-9]{1,8})$/i.exec(String(name || ""))
        return m ? m[1].toLowerCase() : (fallback || "")
    }

    function prepareSaveDialog(purpose, sourceUrl, dialogTitle, filters, suffix, suggestedName) {
        saveFileDialog.purpose = purpose
        saveFileDialog.sourceUrl = sourceUrl || ""
        saveFileDialog.title = dialogTitle
        saveFileDialog.nameFilters = filters
        saveFileDialog.defaultSuffix = suffix || ""
        const folder = defaultFolderUrl()
        saveFileDialog.currentFolder = folder
        if (suggestedName && folder !== "")
            saveFileDialog.selectedFile = folder.replace(/\/+$/, "") + "/" + encodeURIComponent(suggestedName)
        else
            saveFileDialog.selectedFile = ""
        saveFileDialog.open()
    }
    function askSavePage() {
        const tab = pageTarget()
        if (!tab || tab.showingInternal) {
            notify("Saving is unavailable for this page.")
            return
        }
        const name = safeName(tab.title || "page", "page") + ".html"
        prepareSaveDialog("page", "", "Save page as...", ["Complete webpage (*.html)"], "html", name)
    }
    function askPrintPage() {
        const tab = pageTarget()
        if (!tab || tab.showingInternal) {
            notify("Printing is unavailable for this page.")
            return
        }
        const name = safeName(tab.title || "page", "page") + ".pdf"
        prepareSaveDialog("pdf", "", "Print to PDF", ["PDF document (*.pdf)"], "pdf", name)
    }
    function askSaveLink(url) {
        const u = String(url || "")
        if (u === "") return
        const name = suggestedNameFromUrl(u, "link", "")
        prepareSaveDialog("link", u, "Save link as...", ["All files (*)"], "", name)
    }
    function askSaveImage(url) {
        const u = String(url || "")
        if (u === "") return
        const name = suggestedNameFromUrl(u, "image", "png")
        prepareSaveDialog("image", u, "Save image as...",
            ["Images (*.png *.jpg *.jpeg *.gif *.webp *.svg *.bmp *.ico *.avif)", "All files (*)"],
            extensionOf(name, "png"), name)
    }
    function askSaveMedia(url) {
        const u = String(url || "")
        if (u === "") return
        const data = pageMenuData || ({})
        const isVideo = Number(data.mediaType || 0) === 2
        const fallback = isVideo ? "video" : "audio"
        const ext = isVideo ? "mp4" : "mp3"
        const name = suggestedNameFromUrl(u, fallback, ext)
        prepareSaveDialog("media", u, isVideo ? "Save video as..." : "Save audio as...",
            ["All files (*)"], ext, name)
    }
    function handleSaveDialogAccepted(purpose, sourceUrl, fileUrl) {
        const path = localPathFromUrl(fileUrl)
        saveFileDialog.purpose = ""
        saveFileDialog.sourceUrl = ""
        if (path === "") return
        const parts = splitPath(path)
        const tab = pageTarget()
        if (purpose === "page") {
            if (!tab) { notify("Tab not found."); return }
            tab.savePage(path)
            notify("Page saved: " + parts.name)
        } else if (purpose === "pdf") {
            if (!tab) { notify("Tab not found."); return }
            tab.printToPdf(path)
            notify("PDF export in progress: " + parts.name)
        } else if (purpose === "link" || purpose === "image" || purpose === "media") {
            startDownload(purpose, sourceUrl, parts.dir, parts.name)
        }
    }
    function startDownload(kind, url, directory, fileName) {
        const tab = pageTarget()
        if (!tab) {
            notify("Tab not found.")
            return
        }
        pendingDownload = { kind: kind, url: url || "", directory: directory || "", fileName: fileName || "" }
        pendingDownloadTimer.restart()
        if (kind === "link")
            tab.triggerWebAction(WebEngineView.DownloadLinkToDisk)
        else if (kind === "image")
            tab.triggerWebAction(WebEngineView.DownloadImageToDisk)
        else if (kind === "media")
            tab.triggerWebAction(WebEngineView.DownloadMediaToDisk)
    }
    function refreshActiveDownload() {
        let info = null
        for (let i = 0; i < downloadModel.count; i++) {
            const d = downloadModel.get(i)
            if (d.finished || d.failed) continue
            info = {
                key: d.key,
                name: String(d.name || "Download"),
                received: Number(d.received || 0),
                total: Number(d.total || 0),
                paused: d.paused === true
            }
            break
        }
        activeDownloadInfo = info
    }
    function trackDownload(download, fallbackName) {
        if (!download) return
        const key = "dl_" + (++root.downloadSeq)
        root.downloadRequests[key] = download
        downloadModel.insert(0, {
            key: key,
            name: String(download.downloadFileName || fallbackName || download.suggestedFileName || "Download"),
            url: download.url ? download.url.toString() : "",
            directory: String(download.downloadDirectory || ""),
            received: Number(download.receivedBytes || 0),
            total: Number(download.totalBytes || 0),
            finished: download.isFinished === true,
            failed: Number(download.state) >= 3,
            paused: download.isPaused === true
        })
        function refreshEntry() {
            for (let i = 0; i < downloadModel.count; i++) {
                if (downloadModel.get(i).key !== key) continue
                downloadModel.setProperty(i, "name",
                    String(download.downloadFileName || fallbackName || download.suggestedFileName || "Download"))
                downloadModel.setProperty(i, "directory", String(download.downloadDirectory || ""))
                downloadModel.setProperty(i, "received", Number(download.receivedBytes || 0))
                downloadModel.setProperty(i, "total", Number(download.totalBytes || 0))
                downloadModel.setProperty(i, "finished", download.isFinished === true)
                downloadModel.setProperty(i, "failed", Number(download.state) >= 3)
                downloadModel.setProperty(i, "paused", download.isPaused === true)
                break
            }
            root.refreshActiveDownload()
        }
        download.receivedBytesChanged.connect(refreshEntry)
        download.totalBytesChanged.connect(refreshEntry)
        download.downloadFileNameChanged.connect(refreshEntry)
        download.downloadDirectoryChanged.connect(refreshEntry)
        download.stateChanged.connect(refreshEntry)
        download.isFinishedChanged.connect(refreshEntry)
        download.isPausedChanged.connect(refreshEntry)
        refreshEntry()
    }
    function downloadIndexByKey(key) {
        for (let i = 0; i < downloadModel.count; i++)
            if (downloadModel.get(i).key === key) return i
        return -1
    }
    function pauseDownload(key) {
        const req = root.downloadRequests[key]
        if (!req) return
        try {
            if (Number(req.state) === 1 && !req.isPaused)
                req.pause()
        } catch (e) {
            console.log("[Download] unable to pause download:", e)
        }
    }
    function resumeDownload(key) {
        const req = root.downloadRequests[key]
        if (!req) return
        try {
            const state = Number(req.state)
            if (state === 1 || state === 4)
                req.resume()
        } catch (e) {
            console.log("[Download] unable to resume download:", e)
        }
    }
    function removeDownload(key) {
        const idx = downloadIndexByKey(key)
        if (idx < 0) return
        const req = root.downloadRequests[key]
        if (req) {
            try {
                const state = Number(req.state)
                if (state === 0 || state === 1)
                    req.cancel()
            } catch (e) {
                console.log("[Download] unable to cancel download:", e)
            }
            delete root.downloadRequests[key]
        }
        for (let i = downloadModel.count - 1; i >= 0; i--)
            if (downloadModel.get(i).key === key)
                downloadModel.remove(i)
        root.refreshActiveDownload()
    }
    function handleDownloadRequested(download) {
        if (!download) return
        pendingDownloadTimer.stop()
        const pending = pendingDownload
        pendingDownload = null
        if (pending && pending.directory !== "") {
            download.downloadDirectory = pending.directory
            download.downloadFileName = pending.fileName
        } else {
            const dir = defaultDownloadDir()
            if (dir !== "") download.downloadDirectory = dir
            if (pending && pending.fileName)
                download.downloadFileName = pending.fileName
        }
        try {
            download.accept()
        } catch (e) {
            console.log("[Download] unable to accept download:", e)
        }
        const name = download.downloadFileName || download.suggestedFileName || ""
        root.trackDownload(download, name)
        notify(name !== "" ? "Download started: " + name : "Download started.")
    }

    /// Opens the tab context menu for the given tab at position (x, y).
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
        const folderList = []
        for (let i = 0; i < folderModel.count; i++) {
            const f = folderModel.get(i)
            if (f.workspaceId === originWs)
                folderList.push({ folderId: f.folderId, name: f.name })
        }
        tabContextMenu.folderList = folderList
        tabContextMenu.openAt(x, y)
    }

    /// Opens the folder context menu at cursor position (x, y).
    function openFolderContextMenu(folderId, x, y) {
        const i = folderIndexById(folderId)
        if (i < 0) return
        folderContextMenu.folderId = folderId
        folderContextMenu.folderName = folderModel.get(i).name
        folderContextMenu.openAt(x, y)
    }

    TextEdit { id: clipboardHelper; visible: false }

    TextToSpeech {
        id: speech
        locale: Qt.locale("en_US")
        onStateChanged: (state) => {
            root.speechActive = state === TextToSpeech.Speaking
                || state === TextToSpeech.Synthesizing
                || state === TextToSpeech.Paused
        }
    }

    Rectangle {
        id: toast
        z: 2000
        visible: opacity > 0
        opacity: root.toastText !== "" ? 1 : 0
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 28
        width: Math.min(root.width - 80, Math.max(120, toastLabel.implicitWidth + 32))
        height: 40
        radius: 10
        color: root.dark ? "#3b3d42" : "#303236"
        border.color: root.hi
        border.width: 1
        Behavior on opacity { NumberAnimation { duration: 140 } }

        Text {
            id: toastLabel
            anchors.centerIn: parent
            width: parent.width - 24
            text: root.toastText
            color: "#ffffff"
            font.pixelSize: 13
            elide: Text.ElideRight
            horizontalAlignment: Text.AlignHCenter
        }
        Timer {
            id: toastTimer
            interval: 2800
            onTriggered: root.toastText = ""
        }
        function showMessage(message) {
            root.toastText = String(message || "")
            toastTimer.restart()
        }
    }

    FileDialog {
        id: saveFileDialog
        property string purpose: ""
        property string sourceUrl: ""
        fileMode: FileDialog.SaveFile
        title: "Save as"
        acceptLabel: "Save"
        rejectLabel: "Cancel"
        onAccepted: root.handleSaveDialogAccepted(purpose, sourceUrl, selectedFile)
        onRejected: {
            saveFileDialog.purpose = ""
            saveFileDialog.sourceUrl = ""
        }
    }

    Timer {
        id: pendingDownloadTimer
        interval: 3000
        onTriggered: root.pendingDownload = null
    }
    Timer {
        id: mediaRefreshTimer
        interval: 800
        repeat: true
        running: true
        onTriggered: root.refreshMediaState()
    }
    Timer {
        id: mediaCommandTimer
        interval: 220
        repeat: false
        onTriggered: root.refreshMediaState()
    }

    Connections {
        target: root.webProfile
        ignoreUnknownSignals: true
        function onDownloadRequested(download) { root.handleDownloadRequested(download) }
    }
    Connections {
        target: root.privateProfile
        ignoreUnknownSignals: true
        function onDownloadRequested(download) { root.handleDownloadRequested(download) }
    }

    Component.onCompleted: {
        webProfile = webProfilePrototype.instance()
        privateProfile = privateProfilePrototype.instance()
        if (typeof thinScrollbarScript !== "undefined" && thinScrollbarScript) {
            if (webProfile && webProfile.userScripts)
                webProfile.userScripts.insert(thinScrollbarScript)
            if (privateProfile && privateProfile.userScripts)
                privateProfile.userScripts.insert(thinScrollbarScript)
        }
        pinned = settings.pinned
        showTabs = settings.showTabs
        webTheme.setDark(dark)
        createDefaultWorkspace()
    }
}

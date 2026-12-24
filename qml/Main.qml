import QtQuick
import QtQuick.Window
import QtWebEngine
import "settings"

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
    readonly property alias tabs: tabModel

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

    function newTab(url) {
        tabModel.append({startUrl: url, title: "Nouvel onglet", icon: "", url: url})
        current = tabModel.count - 1
        sync()
    }
    function closeTab(i) {
        if (i < 0) return
        tabModel.remove(i)
        if (i < current || current >= tabModel.count) current--
        sync()
        if (tabModel.count === 0) palette.show(true)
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

    Shortcut { sequence: "Ctrl+T"; onActivated: palette.show(true) }
    Shortcut { sequence: "Ctrl+L"; onActivated: palette.show(false) }
    Shortcut { sequence: "Ctrl+W"; onActivated: root.closeTab(root.current) }
    Shortcut { sequence: "Ctrl+S"; onActivated: root.pinned = !root.pinned }
    Shortcut { sequence: "Ctrl+,"; onActivated: root.go("kumo://settings", false) }
    Shortcut { sequence: "Ctrl+Tab"; onActivated: if (tabModel.count) root.current = (root.current + 1) % tabModel.count }
    Shortcut { sequence: "Alt+Left"; onActivated: if (root.view) root.view.goBack() }
    Shortcut { sequence: "Alt+Right"; onActivated: if (root.view) root.view.goForward() }
    Shortcut { sequences: ["Ctrl+R", "F5"]; onActivated: if (root.view) root.view.reload() }
    Shortcut { sequence: "Ctrl+M"; onActivated: root.showMinimized() }
    Shortcut { sequence: "F11"; onActivated: root.visibility === Window.Maximized ? root.showNormal() : root.showMaximized() }
    Shortcut { sequence: "Ctrl+Q"; onActivated: Qt.quit() }

    Component.onCompleted: {
        webProfile = webProfilePrototype.instance()
        pinned = settings.pinned
        showTabs = settings.showTabs
        webTheme.setDark(dark)
        newTab(settings.homePage)
    }
}

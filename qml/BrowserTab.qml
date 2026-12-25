import QtQuick
import QtWebEngine
import "internal/kumoRouter.js" as KumoRouter

Item {
    id: tab
    required property var browser
    property url url: ""
    property var profile: null

    readonly property bool showingInternal: KumoRouter.isInternal(url)
    readonly property string title: showingInternal
        ? (KumoRouter.normalize(url) === "settings" ? "Paramètres — Kumo" : "Kumo")
        : (web.title !== "" ? web.title : "Nouvel onglet")
    readonly property string icon: showingInternal ? "" : web.icon.toString()
    readonly property bool canGoBack: showingInternal ? true : web.canGoBack
    readonly property bool canGoForward: showingInternal ? false : web.canGoForward

    signal newWindowRequested(var request)
    signal windowCloseRequested()

    function applyUrl() {
        if (KumoRouter.isInternal(url)) {
            loadInternal()
        } else {
            unloadInternal()
            const s = url.toString()
            if (s !== "" && s !== "about:blank" && web.url.toString() !== s)
                web.url = url
        }
    }
    function loadInternal() {
        const src = Qt.resolvedUrl(KumoRouter.sourceFor(url))
        pageLoader.setSource(src, { browser: tab.browser })
    }
    function unloadInternal() {
        if (pageLoader.source.toString() !== "")
            pageLoader.setSource("")
    }
    function goBack() {
        if (showingInternal) {
            const u = web.url.toString()
            if (u !== "" && u !== "about:blank")
                tab.url = web.url
        } else if (web.canGoBack) {
            web.goBack()
        }
    }
    function goForward() {
        if (!showingInternal && web.canGoForward)
            web.goForward()
    }
    function reload() {
        if (showingInternal)
            loadInternal()
        else
            web.reload()
    }
    function openRequest(request) {
        request.openIn(web)
    }

    onUrlChanged: applyUrl()
    Component.onCompleted: applyUrl()

    WebEngineView {
        id: web
        anchors.fill: parent
        visible: !tab.showingInternal
        profile: tab.profile
        backgroundColor: tab.browser ? tab.browser.bg : "#222226"
        onUrlChanged: {
            if (!tab.showingInternal && tab.url.toString() !== url.toString())
                tab.url = url
        }
        onNewWindowRequested: request => tab.newWindowRequested(request)
        onWindowCloseRequested: tab.windowCloseRequested()
        onContextMenuRequested: request => {
            // Supprime le menu par défaut de Chromium et affiche le nôtre
            request.accepted = true
            const p = web.mapToItem(null, request.position.x, request.position.y)
            tab.browser.openPageContextMenu(p.x, p.y)
        }
        Component.onCompleted: webTheme.attach(devToolsId)
        Component.onDestruction: webTheme.detach(devToolsId)
    }

    // Pages internes kumo://
    Item {
        anchors.fill: parent
        visible: tab.showingInternal

        Loader {
            id: pageLoader
            anchors.fill: parent
        }

        // Clic droit sur les pages internes : menu contextuel de page
        MouseArea {
            id: internalContextMouse
            anchors.fill: parent
            acceptedButtons: Qt.RightButton
            onPressed: (mouse) => {
                if (mouse.button === Qt.RightButton) {
                    const p = internalContextMouse.mapToItem(null, mouse.x, mouse.y)
                    tab.browser.openPageContextMenu(p.x, p.y)
                    mouse.accepted = true
                }
            }
            // Ne pas bloquer le défilement de la page interne
            onWheel: (wheel) => { wheel.accepted = false }
        }
    }
}

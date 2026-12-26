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
    readonly property bool audible: !showingInternal && web.recentlyAudible
    readonly property bool canGoBack: showingInternal ? true : web.canGoBack
    readonly property bool canGoForward: showingInternal ? false : web.canGoForward
    property string pageLanguage: ""
    property real slideOffset: 0
    property alias webView: web
    transform: Translate { x: tab.slideOffset }

    signal newWindowRequested(var request)
    signal windowCloseRequested()
    signal pdfPrintingFinished(string filePath, bool success)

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
    function updatePageLanguage() {
        if (showingInternal) {
            pageLanguage = ""
            return
        }
        web.runJavaScript("(function(){ return (document.documentElement && document.documentElement.lang) || navigator.language || ''; })()", function(result) {
            if (typeof result === "string" && result !== "") {
                tab.pageLanguage = result
                if (tab.browser && typeof tab.browser.updatePageMenuLanguage === "function")
                    tab.browser.updatePageMenuLanguage(tab, result)
            }
        })
    }
    function contextMenuData(request) {
        const linkUrl = request && request.linkUrl ? request.linkUrl.toString() : ""
        const mediaUrl = request && request.mediaUrl ? request.mediaUrl.toString() : ""
        const pageUrl = web.url ? web.url.toString() : (tab.url ? tab.url.toString() : "")
        return {
            internal: false,
            pageUrl: pageUrl,
            pageTitle: tab.title,
            pageLanguage: tab.pageLanguage,
            linkUrl: linkUrl,
            linkText: request && request.linkText ? String(request.linkText) : "",
            selectedText: request && request.selectedText ? String(request.selectedText) : "",
            mediaUrl: mediaUrl,
            mediaType: request && request.mediaType !== undefined ? Number(request.mediaType) : 0,
            mediaFlags: request && request.mediaFlags !== undefined ? Number(request.mediaFlags) : 0,
            editFlags: request && request.editFlags !== undefined ? Number(request.editFlags) : 0,
            isContentEditable: !!(request && request.isContentEditable),
            canGoBack: web.canGoBack,
            canGoForward: web.canGoForward
        }
    }
    function internalContextMenuData() {
        return {
            internal: true,
            pageUrl: tab.url ? tab.url.toString() : "",
            pageTitle: tab.title,
            pageLanguage: "",
            linkUrl: "",
            linkText: "",
            selectedText: "",
            mediaUrl: "",
            mediaType: 0,
            mediaFlags: 0,
            editFlags: 0,
            isContentEditable: false,
            canGoBack: tab.canGoBack,
            canGoForward: tab.canGoForward
        }
    }
    function triggerWebAction(action) {
        web.triggerWebAction(action)
    }
    function runJavaScript(script, callback) {
        web.runJavaScript(script, callback)
    }
    function savePage(path) {
        if (path)
            web.save(String(path), WebEngineDownloadRequest.CompleteHtmlSaveFormat)
    }
    function printToPdf(path) {
        if (path)
            web.printToPdf(String(path))
    }
    function deleteSelection() {
        web.runJavaScript("(function(){ const el = document.activeElement; if (el && (el.isContentEditable || /^(INPUT|TEXTAREA)$/.test(el.tagName))) { document.execCommand('delete'); return true; } return false; })()")
    }
    function togglePictureInPicture(mediaUrl, callback) {
        const target = JSON.stringify(String(mediaUrl || ""))
        if (pipPollTimer.running) {
            pipPollTimer.stop()
            pipPollTimer.pendingCallback = null
        }
        const script = "(function(){"
            + "var targetUrl=" + target + ";"
            + "if (document.documentElement) delete document.documentElement.dataset.kumoPipStatus;"
            + "if (document.pictureInPictureElement) { document.exitPictureInPicture().catch(function(){}); return 'exited'; }"
            + "var vids=Array.prototype.slice.call(document.querySelectorAll('video'));"
            + "if (!vids.length) return 'no-video';"
            + "var v=vids.find(function(x){ return targetUrl && (x.currentSrc===targetUrl || x.src===targetUrl); })"
            + " || vids.find(function(x){ return !x.paused; }) || vids[0];"
            + "if (!v || typeof v.requestPictureInPicture!=='function') return 'unsupported';"
            + "try {"
            + "  var p = v.requestPictureInPicture();"
            + "  if (p && typeof p.then==='function') {"
            + "    p.then(function(){ document.documentElement.dataset.kumoPipStatus = 'ok'; })"
            + "     .catch(function(e){ document.documentElement.dataset.kumoPipStatus = 'error:' + (e && e.message ? e.message : 'refuse'); });"
            + "  } else if (document.documentElement) {"
            + "    document.documentElement.dataset.kumoPipStatus = 'ok';"
            + "  }"
            + "} catch (e) { return 'unsupported'; }"
            + "return 'requested';"
            + "})()"
        web.runJavaScript(script, function(result) {
            if (result === "requested") {
                pipPollTimer.pendingCallback = callback
                pipPollTimer.restart()
            } else if (callback) {
                callback(result)
            }
        })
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
        onLoadingChanged: info => {
            if (!tab.showingInternal && info.status === WebEngineView.LoadSucceededStatus)
                tab.updatePageLanguage()
        }
        onPdfPrintingFinished: (filePath, success) => tab.pdfPrintingFinished(filePath, success)
        onContextMenuRequested: request => {
            // Supprime le menu par défaut de Chromium et affiche le nôtre
            request.accepted = true
            const p = web.mapToItem(null, request.position.x, request.position.y)
            tab.updatePageLanguage()
            const data = tab.contextMenuData(request)
            tab.browser.openPageContextMenu(p.x, p.y, data, tab)
        }
        Component.onCompleted: webTheme.attach(devToolsId)
        Component.onDestruction: webTheme.detach(devToolsId)
    }

    Timer {
        id: pipPollTimer
        interval: 350
        repeat: false
        property var pendingCallback: null
        onTriggered: {
            const cb = pendingCallback
            pendingCallback = null
            web.runJavaScript("(function(){ var s = document.documentElement.dataset.kumoPipStatus || ''; delete document.documentElement.dataset.kumoPipStatus; return s; })()", function(status) {
                if (!cb)
                    return
                if (status === "ok")
                    cb("ok")
                else if (typeof status === "string" && status.indexOf("error:") === 0)
                    cb("rejected")
                else
                    cb("unknown")
            })
        }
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
                    tab.browser.openPageContextMenu(p.x, p.y, tab.internalContextMenuData(), tab)
                    mouse.accepted = true
                }
            }
            // Ne pas bloquer le défilement de la page interne
            onWheel: (wheel) => { wheel.accepted = false }
        }
    }
}

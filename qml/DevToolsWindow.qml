import QtQuick
import QtQuick.Window
import QtWebEngine

// Fenêtre DevTools (Inspecter) rattachée à l'onglet ciblé.
Window {
    id: win
    width: 980
    height: 640
    visible: true
    title: "Outils de développement — Kumo"
    color: win.browser ? win.browser.bg : "#202124"

    property var browser: null
    property var inspectedTab: null
    property var targetView: null

    WebEngineView {
        id: dev
        anchors.fill: parent
        inspectedView: win.targetView
        backgroundColor: win.browser ? win.browser.bg : "#202124"
        onNewWindowRequested: request => request.openIn(dev)
    }

    Connections {
        target: win.inspectedTab
        ignoreUnknownSignals: true
        function onDestroyed() { win.close() }
    }

    onClosing: {
        if (win.browser)
            win.browser.forgetDevToolsWindow(win)
    }
}

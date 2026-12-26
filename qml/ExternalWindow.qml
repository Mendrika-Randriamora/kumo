import QtQuick
import QtQuick.Window
import QtWebEngine

// Fenêtre de navigation autonome (nouvelle fenêtre ou fenêtre privée).
Window {
    id: win
    width: 1000
    height: 700
    visible: true
    color: win.browser ? win.browser.bg : "#222226"
    title: (web.title !== "" ? web.title : "Kumo")
        + (win.privateWindow ? " — Fenêtre privée" : "")

    property var browser: null
    property var webProfileRef: null
    property bool privateWindow: false
    property url initialUrl: ""
    property alias view: web

    WebEngineView {
        id: web
        anchors.fill: parent
        profile: win.webProfileRef
        url: win.initialUrl
        backgroundColor: win.browser ? win.browser.bg : "#222226"

        onNewWindowRequested: request => {
            if (win.browser) {
                const w = win.browser.createExternalWindow("", win.privateWindow)
                if (w)
                    request.openIn(w.view)
                else
                    request.openIn(web)
            } else {
                request.openIn(web)
            }
        }
        Component.onCompleted: {
            if (win.browser)
                webTheme.setDark(win.browser.dark)
            webTheme.attach(devToolsId)
        }
        Component.onDestruction: webTheme.detach(devToolsId)
    }

    onClosing: {
        if (win.browser)
            win.browser.forgetExternalWindow(win)
        if (web.devToolsId)
            webTheme.detach(web.devToolsId)
    }
}

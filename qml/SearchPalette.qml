import QtQuick
import QtQuick.Controls

Popup {
    id: pal
    required property var browser
    property bool forNewTab: true
    property var results: []

    width: Math.min(720, browser.width - 40)
    x: (browser.width - width) / 2
    y: browser.height * 0.25
    padding: 10; modal: true; focus: true
    closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside
    background: Rectangle { color: pal.browser.pop; radius: 16; border.color: pal.browser.hi }

    function show(newTab) {
        forNewTab = newTab
        input.text = !newTab && browser.view ? browser.view.url.toString() : ""
        refresh()
        open()
        input.forceActiveFocus()
        input.selectAll()
    }
    function refresh() {
        const q = input.text.trim().toLowerCase()
        const match = s => s.toLowerCase().includes(q)
        const out = []
        if (q) out.push({title: input.text, hint: "Ouvrir ou chercher", url: input.text, tab: -1})
        for (let i = 0; i < browser.tabs.count; i++) {
            const t = browser.tabs.get(i)
            if (i !== browser.current && t.workspaceId === browser.activeWorkspaceId && match(t.title))
                out.push({title: t.title, hint: "Aller à l’onglet", url: "", tab: i})
        }
        const allBookmarks = [...bookmarks, ...personal]
        for (const f of folders) allBookmarks.push(...f.items)
        for (const b of allBookmarks)
            if (match(b.title + " " + b.url))
                out.push({title: b.title, hint: b.url, url: b.url, tab: -1})
        results = out.slice(0, 6)
        list.currentIndex = 0
    }
    function accept(i) {
        const r = results[i]
        if (!r) return
        close()
        if (r.tab >= 0) {
            browser.current = r.tab
            if (browser.libraryActive)
                browser.libraryActive = false
        } else {
            browser.go(r.url, forNewTab)
        }
    }

    contentItem: Column {
        spacing: 8
        TextField {
            id: input
            width: parent.width
            placeholderText: "Rechercher…"
            placeholderTextColor: pal.browser.dim
            color: pal.browser.fg; font.pixelSize: 17
            background: Item {}
            onTextEdited: pal.refresh()
            onAccepted: pal.accept(list.currentIndex)
            Keys.onDownPressed: list.incrementCurrentIndex()
            Keys.onUpPressed: list.decrementCurrentIndex()
        }
        Rectangle { width: parent.width; height: 1; color: pal.browser.hi }
        ListView {
            id: list
            width: parent.width; height: contentHeight
            model: pal.results
            delegate: Rectangle {
                required property var modelData
                required property int index
                width: list.width; height: 44; radius: 10
                color: ListView.isCurrentItem ? pal.browser.hi : "transparent"
                Text {
                    x: 12; width: parent.width - hint.width - 36
                    anchors.verticalCenter: parent.verticalCenter
                    text: modelData.title; elide: Text.ElideRight; color: pal.browser.fg
                }
                Text {
                    id: hint
                    anchors.right: parent.right; anchors.rightMargin: 12
                    anchors.verticalCenter: parent.verticalCenter
                    text: modelData.hint; color: pal.browser.dim
                }
                MouseArea { anchors.fill: parent; onClicked: pal.accept(index) }
            }
        }
    }
}

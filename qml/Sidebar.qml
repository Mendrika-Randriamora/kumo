import QtQuick
import QtQuick.Controls
import QtQuick.Controls.impl
import QtQuick.Layouts

Rectangle {
    id: bar
    required property var browser
    readonly property alias pointer: hover.hovered
    signal newTabRequested()
    property var foldersExpanded: ({})
    property string currentUrl: ""
    width: 256
    color: browser.side
    HoverHandler { id: hover; onHoveredChanged: bar.pointerChanged() }
    MouseArea { anchors.fill: parent } // bloque les clics vers la page

    function toggleFolder(i) {
        const e = Object.assign({}, foldersExpanded)
        e[i] = !e[i]
        foldersExpanded = e
    }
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
    Component.onCompleted: syncAddress()

    component Btn: Rectangle {
        id: btn
        property string label: ""
        property string icon: ""
        property string tip: ""
        property bool active: false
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

    component Favicon: Item {
        id: fv
        property string url: ""
        property string src: ""
        property string title: ""
        property color fallbackColor: "#888888"
        property int size: 20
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
        color: mouse.containsMouse ? bar.browser.hi : "transparent"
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
                color: bar.browser.fg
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
            hoverEnabled: true
            onClicked: mr.clicked()
        }
    }

    component FolderGlyph: Item {
        implicitWidth: 16; implicitHeight: 15
        Rectangle {
            x: 1; y: 0; width: 8; height: 4; radius: 1
            color: bar.browser.fg
        }
        Rectangle {
            x: 1; y: 3; width: 14; height: 11; radius: 2
            color: "transparent"
            border.color: bar.browser.fg
            border.width: 1.5
        }
    }

    ColumnLayout {
        anchors.fill: parent; anchors.margins: 8; spacing: 8

        // Barre d'outils : historique, navigation, menu (icônes Adwaita)
        Item {
            Layout.fillWidth: true; implicitHeight: 32
            DragHandler { target: null; onActiveChanged: if (active) bar.browser.startSystemMove() }
            RowLayout {
                anchors.fill: parent; spacing: 4
                Btn {
                    icon: "document-open-recent-symbolic"
                    tip: "Historique"
                    onClicked: historyMenu.opened ? historyMenu.close() : historyMenu.open()
                }
                Item { Layout.fillWidth: true }
                Btn {
                    icon: "go-previous-symbolic"
                    tip: "Précédent (Alt+←)"
                    onClicked: if (bar.browser.view) bar.browser.view.goBack()
                }
                Btn {
                    icon: "go-next-symbolic"
                    tip: "Suivant (Alt+→)"
                    onClicked: if (bar.browser.view) bar.browser.view.goForward()
                }
                Btn {
                    icon: "view-refresh-symbolic"
                    tip: "Actualiser (Ctrl+R)"
                    onClicked: if (bar.browser.view) bar.browser.view.reload()
                }
                Btn {
                    id: menuBtn
                    icon: "open-menu-symbolic"; tip: "Menu"
                    onClicked: appMenu.opened ? appMenu.close() : appMenu.open()
                }
            }
        }

        // Champ d'adresse / recherche
        Item {
            Layout.fillWidth: true
            implicitHeight: 34

            TextField {
                id: address
                anchors.fill: parent
                leftPadding: 36; rightPadding: 36
                horizontalAlignment: TextInput.AlignHCenter
                placeholderText: "Rechercher ou saisir une adresse"
                placeholderTextColor: bar.browser.dim
                color: bar.browser.fg
                selectByMouse: true
                font.pixelSize: 13
                background: Rectangle {
                    color: bar.browser.pop
                    radius: 8
                    border.color: address.activeFocus ? bar.browser.hi : "transparent"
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
                tip: "Copier le lien"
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

        // Grille des favoris
        GridLayout {
            Layout.fillWidth: true
            columns: 3; rowSpacing: 8; columnSpacing: 8
            Repeater {
                model: bookmarks
                Rectangle {
                    required property var modelData
                    Layout.fillWidth: true; implicitHeight: 46; radius: 10
                    color: tileMouse.containsMouse ? bar.browser.hi : bar.browser.pop
                    Favicon {
                        anchors.centerIn: parent
                        size: 22
                        url: modelData.url
                        title: modelData.title
                        fallbackColor: modelData.color
                    }
                    MouseArea {
                        id: tileMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: bar.browser.go(modelData.url, false)
                    }
                    ToolTip.visible: tileMouse.containsMouse
                    ToolTip.text: modelData.title
                    ToolTip.delay: 500
                }
            }
        }

        // Section Personal défilante : dossiers, favoris, nouvel onglet, onglets
        Flickable {
            id: flick
            Layout.fillWidth: true; Layout.fillHeight: true
            clip: true
            contentWidth: width
            contentHeight: contentCol.implicitHeight
            boundsBehavior: Flickable.StopAtBounds
            ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

            ColumnLayout {
                id: contentCol
                width: flick.width
                spacing: 4

                Text {
                    text: "Personal"
                    color: bar.browser.dim
                    font.pixelSize: 12
                    Layout.leftMargin: 4; Layout.topMargin: 4
                    Layout.bottomMargin: 2
                }

                // Dossiers
                Repeater {
                    model: folders
                    ColumnLayout {
                        id: folderBlock
                        required property var modelData
                        required property int index
                        Layout.fillWidth: true
                        spacing: 2

                        Rectangle {
                            Layout.fillWidth: true; implicitHeight: 34; radius: 8
                            color: folderMouse.containsMouse ? bar.browser.hi : "transparent"
                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 6; anchors.rightMargin: 6; spacing: 8
                                Text {
                                    text: bar.foldersExpanded[folderBlock.index] ? "▾" : "▸"
                                    color: bar.browser.dim
                                    font.pixelSize: 11
                                    Layout.preferredWidth: 10
                                }
                                FolderGlyph {}
                                Text {
                                    Layout.fillWidth: true
                                    text: folderBlock.modelData.title
                                    color: bar.browser.fg
                                    font.pixelSize: 13
                                    elide: Text.ElideRight
                                }
                            }
                            MouseArea {
                                id: folderMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                onClicked: bar.toggleFolder(folderBlock.index)
                            }
                        }

                        Repeater {
                            model: bar.foldersExpanded[folderBlock.index] ? folderBlock.modelData.items : []
                            Rectangle {
                                required property var modelData
                                Layout.fillWidth: true; implicitHeight: 32; radius: 8
                                color: folderItemMouse.containsMouse ? bar.browser.hi : "transparent"
                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 30; anchors.rightMargin: 6; spacing: 8
                                    Favicon {
                                        size: 16
                                        url: modelData.url
                                        title: modelData.title
                                        fallbackColor: modelData.color
                                    }
                                    Text {
                                        Layout.fillWidth: true
                                        text: modelData.title
                                        color: bar.browser.fg
                                        font.pixelSize: 13
                                        elide: Text.ElideRight
                                    }
                                }
                                MouseArea {
                                    id: folderItemMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    onClicked: bar.browser.go(modelData.url, false)
                                }
                            }
                        }
                    }
                }

                // Favoris personnels
                Repeater {
                    model: personal
                    Rectangle {
                        required property var modelData
                        Layout.fillWidth: true; implicitHeight: 34; radius: 8
                        color: personalMouse.containsMouse ? bar.browser.hi : "transparent"
                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 8; anchors.rightMargin: 8; spacing: 9
                            Favicon {
                                size: 18
                                url: modelData.url
                                title: modelData.title
                                fallbackColor: modelData.color
                            }
                            Text {
                                Layout.fillWidth: true
                                text: modelData.title
                                color: bar.browser.fg
                                font.pixelSize: 13
                                elide: Text.ElideRight
                            }
                        }
                        MouseArea {
                            id: personalMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: bar.browser.go(modelData.url, false)
                        }
                    }
                }

                // Nouvel onglet
                Rectangle {
                    Layout.fillWidth: true; implicitHeight: 34; radius: 8
                    color: newTabMouse.containsMouse ? bar.browser.hi : bar.browser.pop
                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 8; anchors.rightMargin: 8; spacing: 9
                        Rectangle {
                            width: 20; height: 20; radius: 5
                            color: bar.browser.hi
                            Text {
                                anchors.centerIn: parent
                                text: "+"
                                color: bar.browser.fg
                                font.pixelSize: 15; font.bold: true
                            }
                        }
                        Text {
                            Layout.fillWidth: true
                            text: "Nouvel onglet"
                            color: bar.browser.fg
                            font.pixelSize: 13
                        }
                    }
                    MouseArea {
                        id: newTabMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: bar.newTabRequested()
                    }
                }

                // Liste des onglets
                ColumnLayout {
                    visible: bar.browser.showTabs
                    Layout.fillWidth: true
                    spacing: 4

                    Text {
                        text: "Onglets"
                        color: bar.browser.dim
                        font.pixelSize: 12
                        Layout.leftMargin: 4; Layout.topMargin: 6
                    }

                    Repeater {
                        model: bar.browser.tabs
                        Rectangle {
                            required property int index
                            required property string title
                            required property string icon
                            required property string url
                            Layout.fillWidth: true; implicitHeight: 34; radius: 8
                            color: index === bar.browser.current ? bar.browser.hi : (tabMouse.containsMouse ? bar.browser.pop : "transparent")
                            MouseArea {
                                id: tabMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                onClicked: bar.browser.current = index
                            }
                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 8; anchors.rightMargin: 3; spacing: 7
                                Favicon {
                                    size: 16
                                    url: url
                                    src: icon
                                    title: title
                                    fallbackColor: bar.browser.dim
                                }
                                Text {
                                    Layout.fillWidth: true
                                    text: title
                                    color: bar.browser.fg
                                    font.pixelSize: 13
                                    elide: Text.ElideRight
                                }
                                Btn {
                                    implicitWidth: 24; implicitHeight: 24; label: "×"; tip: "Fermer l’onglet"
                                    onClicked: bar.browser.closeTab(index)
                                }
                            }
                        }
                    }
                }
            }
        }

        // Barre inférieure : onglets, indicateurs, nouvel onglet
        RowLayout {
            Layout.fillWidth: true; spacing: 4
            Btn {
                icon: "user-home-symbolic"
                tip: "Librairie"
                active: bar.browser.showTabs
                onClicked: bar.browser.showTabs = !bar.browser.showTabs
            }
            Item {
                Layout.fillWidth: true; implicitHeight: 24
                Row {
                    anchors.centerIn: parent
                    spacing: 6
                    Repeater {
                        model: bar.browser.tabs.count
                        Rectangle {
                            required property int index
                            width: 7; height: 7; radius: 3.5
                            color: index === bar.browser.current ? bar.browser.fg : bar.browser.dim
                            MouseArea {
                                anchors.fill: parent
                                onClicked: bar.browser.current = index
                            }
                        }
                    }
                }
            }
            Btn { 
                icon: "tab-new-symbolic"; 
                tip: "Nouvel onglet"; 
                onClicked: bar.newTabRequested() 
            }
        }
    }

    // Historique
    Popup {
        id: historyMenu
        parent: bar
        width: 232; padding: 6
        x: 8; y: 42
        height: Math.min(300, 42 + Math.max(1, bar.browser.history.count) * 32)
        modal: false
        closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside
        background: Rectangle {
            color: bar.browser.pop
            border.color: bar.browser.hi
            radius: 10
        }
        contentItem: ColumnLayout {
            width: 220
            spacing: 2
            Text {
                text: bar.browser.history.count === 0 ? "Aucun historique récent" : "Historique"
                color: bar.browser.dim
                font.pixelSize: 12
                Layout.leftMargin: 8; Layout.topMargin: 4; Layout.bottomMargin: 4
            }
            ListView {
                visible: bar.browser.history.count > 0
                Layout.fillWidth: true; Layout.fillHeight: true
                clip: true
                model: bar.browser.history
                delegate: Item {
                    required property var modelData
                    width: ListView.view.width; height: 32
                    MenuRow {
                        anchors.fill: parent
                        label: modelData.title
                        iconUrl: modelData.url
                        onClicked: {
                            bar.browser.go(modelData.url, false)
                            historyMenu.close()
                        }
                    }
                }
            }
        }
    }

    // Menu principal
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
                label: (bar.browser.pinned ? "✓  " : "    ") + "Ne pas masquer la barre latérale"
                shortcut: "Ctrl+S"
                onClicked: { bar.browser.pinned = !bar.browser.pinned; appMenu.close() }
            }
            MenuRow {
                label: "Réduire"
                shortcut: "Ctrl+M"
                onClicked: { appMenu.close(); bar.browser.showMinimized() }
            }
            MenuRow {
                label: bar.browser.visibility === Window.Maximized ? "Restaurer" : "Agrandir"
                shortcut: "F11"
                onClicked: {
                    appMenu.close()
                    bar.browser.visibility === Window.Maximized ? bar.browser.showNormal() : bar.browser.showMaximized()
                }
            }
            MenuRow {
                label: "Nouvel onglet"
                shortcut: "Ctrl+T"
                onClicked: { appMenu.close(); bar.newTabRequested() }
            }
            MenuRow {
                label: "Paramètres"
                shortcut: "Ctrl+,"
                onClicked: { appMenu.close(); bar.browser.go("kumo://settings", false) }
            }
            MenuRow {
                label: "Quitter"
                shortcut: "Ctrl+Q"
                onClicked: { appMenu.close(); Qt.quit() }
            }
        }
    }
}

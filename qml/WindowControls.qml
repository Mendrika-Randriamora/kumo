import QtQuick
import QtQuick.Controls
import QtQuick.Controls.impl

// Boutons de fenêtre style GNOME : visibles uniquement au survol de la zone
Item {
    id: controls
    required property var browser
    readonly property bool maximized: browser.visibility === Window.Maximized
    readonly property bool lit: hover.hovered
    width: container.width + 8; height: container.height + 4
    opacity: lit ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }

    HoverHandler { id: hover }

    // Conteneur coloré pour bien distinguer les boutons du contenu de la page
    Rectangle {
        id: container
        anchors.centerIn: parent
        width: row.implicitWidth + 12
        height: 32
        radius: 16
        color: controls.browser.dark ? "#e62e2e32" : "#ebebebed"
        border.color: controls.browser.hi
        border.width: 1

        Row {
            id: row
            anchors.centerIn: parent
            spacing: 10
            enabled: controls.lit

            component WindowBtn: Rectangle {
                id: btn
                property string icon: ""
                property string tip: ""
                property bool danger: false
                signal clicked()
                readonly property bool hot: mouse.containsMouse
                width: 24; height: 24; radius: 12
                color: danger && hot ? "#e01b24"
                     : hot ? (controls.browser.dark ? Qt.rgba(1, 1, 1, 0.18) : Qt.rgba(0, 0, 0, 0.13))
                     : (controls.browser.dark ? Qt.rgba(1, 1, 1, 0.10) : Qt.rgba(0, 0, 0, 0.08))
                Behavior on color { ColorAnimation { duration: 100 } }
                IconImage {
                    anchors.centerIn: parent
                    name: btn.icon
                    color: btn.danger && btn.hot ? "#ffffff" : controls.browser.fg
                    sourceSize: Qt.size(16, 16)
                    width: 16; height: 16
                }
                MouseArea {
                    id: mouse
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: btn.clicked()
                }
                ToolTip.visible: mouse.containsMouse && btn.tip !== ""
                ToolTip.text: btn.tip
                ToolTip.delay: 400
            }

            WindowBtn {
                icon: "window-minimize-symbolic"
                tip: "Réduire"
                onClicked: controls.browser.showMinimized()
            }
            WindowBtn {
                icon: controls.maximized ? "window-restore-symbolic" : "window-maximize-symbolic"
                tip: controls.maximized ? "Restaurer" : "Agrandir"
                onClicked: {
                    if (controls.maximized) controls.browser.showNormal()
                    else controls.browser.showMaximized()
                }
            }
            WindowBtn {
                icon: "window-close-symbolic"
                tip: "Fermer"
                danger: true
                onClicked: controls.browser.close()
            }
        }
    }
}

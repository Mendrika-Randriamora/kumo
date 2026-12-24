import QtQuick
import QtQuick.Layouts
import ".."

SettingsSection {
    id: section
    title: "Réinitialiser les paramètres"
    description: "Restaure les réglages par défaut de Kumo."

    SettingsRow {
        browser: section.browser
        divider: false

        RowLayout {
            Layout.fillWidth: true
            spacing: 12
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2
                Text {
                    text: "Réinitialiser tous les paramètres"
                    color: section.browser.fg
                    font.pixelSize: 14
                }
                Text {
                    Layout.fillWidth: true
                    text: "Thème, moteur de recherche, page d’accueil et options de la barre latérale."
                    color: section.browser.dim
                    font.pixelSize: 12
                    wrapMode: Text.Wrap
                }
            }
            Rectangle {
                id: resetBtn
                Layout.preferredWidth: resetLabel.implicitWidth + 28
                Layout.preferredHeight: 34
                radius: 9
                color: resetMouse.containsMouse ? section.browser.hi : "transparent"
                border.color: section.browser.hi
                border.width: 1
                Text {
                    id: resetLabel
                    anchors.centerIn: parent
                    text: "Réinitialiser"
                    color: section.browser.fg
                    font.pixelSize: 13
                }
                MouseArea {
                    id: resetMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: section.browser.settings.resetDefaults()
                }
            }
        }
    }
}

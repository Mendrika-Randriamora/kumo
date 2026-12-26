import QtQuick
import QtQuick.Layouts
import ".."

SettingsSection {
    id: section
    title: "Reset settings"
    description: "Restore Kumo's default settings."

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
                    text: "Reset all settings"
                    color: section.browser.fg
                    font.pixelSize: 14
                }
                Text {
                    Layout.fillWidth: true
                    text: "Theme, search engine, home page, and sidebar options."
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
                    text: "Reset"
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

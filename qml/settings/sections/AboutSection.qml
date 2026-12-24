import QtQuick
import QtQuick.Layouts
import ".."

SettingsSection {
    id: section
    title: "À propos de Kumo"
    description: "Informations sur ce navigateur."

    SettingsRow {
        browser: section.browser
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 2
            Text {
                text: "Kumo"
                color: section.browser.fg
                font.pixelSize: 14
                font.bold: true
            }
            Text {
                Layout.fillWidth: true
                text: "Navigateur léger basé sur PySide6 et Qt Quick."
                color: section.browser.dim
                font.pixelSize: 12
                wrapMode: Text.Wrap
            }
        }
    }
    SettingsRow {
        browser: section.browser
        divider: false
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 2
            Text {
                text: "Page de paramètres"
                color: section.browser.fg
                font.pixelSize: 14
            }
            Text {
                Layout.fillWidth: true
                text: "kumo://settings"
                color: section.browser.dim
                font.pixelSize: 12
            }
        }
    }
}

import QtQuick
import QtQuick.Layouts
import ".."

SettingsSection {
    id: section
    title: "About Kumo"
    description: "Information about this browser."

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
                text: "Lightweight browser based on PySide6 and Qt Quick."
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
                text: "Settings page"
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

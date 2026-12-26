import QtQuick
import QtQuick.Layouts
import ".."
import "../settingsCatalog.js" as Catalog

SettingsSection {
    id: section
    title: "Appearance"
    description: "Choose the appearance of the Kumo interface."

    SettingsRow {
        browser: section.browser
        divider: false
        SettingsChoice {
            browser: section.browser
            title: "Theme"
            description: "Colors of the interface and internal pages, and light/dark preference passed to websites."
            options: Catalog.themes
            value: section.browser.settings.theme
            onSelected: value => section.browser.settings.theme = value
        }
    }
}

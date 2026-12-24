import QtQuick
import QtQuick.Layouts
import ".."
import "../settingsCatalog.js" as Catalog

SettingsSection {
    id: section
    title: "Apparence"
    description: "Choisissez l’apparence de l’interface de Kumo."

    SettingsRow {
        browser: section.browser
        divider: false
        SettingsChoice {
            browser: section.browser
            title: "Thème"
            description: "Couleurs utilisées par l’interface et les pages internes."
            options: Catalog.themes
            value: section.browser.settings.theme
            onSelected: value => section.browser.settings.theme = value
        }
    }
}

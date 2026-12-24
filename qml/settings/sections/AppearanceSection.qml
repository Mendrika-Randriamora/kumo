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
            description: "Couleurs de l’interface et des pages internes, et préférence clair/sombre transmise aux sites."
            options: Catalog.themes
            value: section.browser.settings.theme
            onSelected: value => section.browser.settings.theme = value
        }
    }
}

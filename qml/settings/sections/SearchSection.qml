import QtQuick
import QtQuick.Layouts
import ".."
import "../settingsCatalog.js" as Catalog

SettingsSection {
    id: section
    title: "Moteur de recherche"
    description: "Choisissez le moteur de recherche et la page d’accueil de Kumo."

    SettingsRow {
        browser: section.browser
        SettingsChoice {
            browser: section.browser
            title: "Moteur de recherche"
            description: "Utilisé dans la barre d’adresse et la palette."
            options: Catalog.searchEngines
            value: section.browser.settings.searchEngine
            onSelected: value => section.browser.settings.searchEngine = value
        }
    }
    SettingsRow {
        browser: section.browser
        divider: false
        SettingsText {
            browser: section.browser
            title: "Page d’accueil"
            description: "Page ouverte au lancement de Kumo."
            value: section.browser.settings.homePage
            placeholder: "https://www.google.com"
            onEdited: value => {
                const url = section.browser.resolve(value)
                if (url !== "")
                    section.browser.settings.homePage = url
            }
        }
    }
}

import QtQuick
import QtQuick.Layouts
import ".."
import "../settingsCatalog.js" as Catalog

SettingsSection {
    id: section
    title: "Search engine"
    description: "Choose the search engine and home page for Kumo."

    SettingsRow {
        browser: section.browser
        SettingsChoice {
            browser: section.browser
            title: "Search engine"
            description: "Used in the address bar and the palette."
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
            title: "Home page"
            description: "Page opened when Kumo launches."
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

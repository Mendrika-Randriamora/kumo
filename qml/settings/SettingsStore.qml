import QtQuick
import QtCore
import "settingsCatalog.js" as Catalog

Settings {
    id: store
    category: "Kumo"

    property string theme: "system"
    property string searchEngine: "google"
    property string homePage: "https://www.google.com"
    property bool pinned: false
    property bool showTabs: true

    function searchUrl(query) {
        return Catalog.searchUrl(searchEngine, query)
    }

    function searchEngineLabel() {
        return Catalog.searchEngineLabel(searchEngine)
    }

    function resetDefaults() {
        theme = "system"
        searchEngine = "google"
        homePage = "https://www.google.com"
        pinned = false
        showTabs = true
    }
}

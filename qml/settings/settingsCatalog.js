.pragma library

var themes = [
    { id: "system", label: "Système" },
    { id: "light", label: "Clair" },
    { id: "dark", label: "Sombre" }
]

var searchEngines = [
    { id: "google", label: "Google", url: "https://www.google.com/search?q=" },
    { id: "duckduckgo", label: "DuckDuckGo", url: "https://duckduckgo.com/?q=" },
    { id: "bing", label: "Bing", url: "https://www.bing.com/search?q=" },
    { id: "startpage", label: "Startpage", url: "https://www.startpage.com/sp/search?query=" }
]

var sections = [
    {
        id: "appearance",
        title: "Apparence",
        icon: "preferences-desktop-appearance-symbolic",
        source: "sections/AppearanceSection.qml",
        keywords: "apparence apparence thème theme clair sombre système system couleur couleur",
        divider: false
    },
    {
        id: "search",
        title: "Moteur de recherche",
        icon: "system-search-symbolic",
        source: "sections/SearchSection.qml",
        keywords: "recherche moteur google duckduckgo bing startpage page accueil home navigation",
        divider: false
    },
    {
        id: "sidebar",
        title: "Barre latérale",
        icon: "sidebar-show-symbolic",
        source: "sections/SidebarSection.qml",
        keywords: "barre latérale sidebar onglets tabs épingler pin masquer visible",
        divider: true
    },
    {
        id: "reset",
        title: "Réinitialiser les paramètres",
        icon: "view-refresh-symbolic",
        source: "sections/ResetSection.qml",
        keywords: "réinitialiser reset défaut default effacer restaurer",
        divider: true
    },
    {
        id: "about",
        title: "À propos de Kumo",
        icon: "help-about-symbolic",
        source: "sections/AboutSection.qml",
        keywords: "à propos about version kumo navigateur informations",
        divider: false
    }
]

function sectionSource(sectionId) {
    for (var i = 0; i < sections.length; i++)
        if (sections[i].id === sectionId)
            return sections[i].source
    return ""
}

function searchUrl(engineId, query) {
    var q = encodeURIComponent(query)
    for (var i = 0; i < searchEngines.length; i++)
        if (searchEngines[i].id === engineId)
            return searchEngines[i].url + q
    return searchEngines[0].url + q
}

function searchEngineLabel(engineId) {
    for (var i = 0; i < searchEngines.length; i++)
        if (searchEngines[i].id === engineId)
            return searchEngines[i].label
    return searchEngines[0].label
}

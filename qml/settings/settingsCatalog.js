.pragma library

var themes = [
    { id: "system", label: "System" },
    { id: "light", label: "Light" },
    { id: "dark", label: "Dark" }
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
        title: "Appearance",
        icon: "preferences-desktop-appearance-symbolic",
        source: "sections/AppearanceSection.qml",
        keywords: "appearance theme light dark system color colours",
        divider: false
    },
    {
        id: "search",
        title: "Search engine",
        icon: "system-search-symbolic",
        source: "sections/SearchSection.qml",
        keywords: "search engine google duckduckgo bing startpage home page navigation",
        divider: false
    },
    {
        id: "sidebar",
        title: "Sidebar",
        icon: "sidebar-show-symbolic",
        source: "sections/SidebarSection.qml",
        keywords: "sidebar tabs pin unpin hide visible",
        divider: true
    },
    {
        id: "reset",
        title: "Reset settings",
        icon: "view-refresh-symbolic",
        source: "sections/ResetSection.qml",
        keywords: "reset default defaults clear restore",
        divider: true
    },
    {
        id: "about",
        title: "About Kumo",
        icon: "help-about-symbolic",
        source: "sections/AboutSection.qml",
        keywords: "about version kumo browser information",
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

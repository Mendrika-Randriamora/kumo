.pragma library

function isInternal(url) {
    return /^kumo:\/\//i.test(String(url || ""))
}

function normalize(url) {
    var s = String(url || "")
    s = s.replace(/^kumo:\/\//i, "")
    s = s.split("#")[0].split("?")[0]
    s = s.replace(/^\/+|\/+$/g, "")
    return s.toLowerCase()
}

function sourceFor(url) {
    var page = normalize(url)
    if (page === "settings")
        return "settings/SettingsPage.qml"
    return "internal/NotFoundPage.qml"
}

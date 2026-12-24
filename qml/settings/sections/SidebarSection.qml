import QtQuick
import QtQuick.Layouts
import ".."

SettingsSection {
    id: section
    title: "Barre latérale"
    description: "Comportement et contenu de la barre latérale."

    SettingsRow {
        browser: section.browser
        SettingsToggle {
            browser: section.browser
            title: "Ne pas masquer la barre latérale"
            description: "La barre latérale reste toujours visible (Ctrl+S)."
            checked: section.browser.pinned
            onToggled: checked => section.browser.pinned = checked
        }
    }
    SettingsRow {
        browser: section.browser
        divider: false
        SettingsToggle {
            browser: section.browser
            title: "Afficher la liste des onglets"
            description: "Affiche la liste détaillée des onglets dans la barre latérale."
            checked: section.browser.showTabs
            onToggled: checked => section.browser.showTabs = checked
        }
    }
}

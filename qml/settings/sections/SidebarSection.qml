import QtQuick
import QtQuick.Layouts
import ".."

SettingsSection {
    id: section
    title: "Sidebar"
    description: "Behavior and content of the sidebar."

    SettingsRow {
        browser: section.browser
        SettingsToggle {
            browser: section.browser
            title: "Never hide the sidebar"
            description: "The sidebar always stays visible (Ctrl+S)."
            checked: section.browser.pinned
            onToggled: checked => section.browser.pinned = checked
        }
    }
    SettingsRow {
        browser: section.browser
        divider: false
        SettingsToggle {
            browser: section.browser
            title: "Show tab list"
            description: "Show the detailed tab list in the sidebar."
            checked: section.browser.showTabs
            onToggled: checked => section.browser.showTabs = checked
        }
    }
}

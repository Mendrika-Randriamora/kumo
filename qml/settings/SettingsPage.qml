import QtQuick
import QtQuick.Controls
import QtQuick.Controls.impl
import QtQuick.Layouts
import ".."
import "settingsCatalog.js" as Catalog

Item {
    id: page
    property var browser
    property string currentSection: "appearance"
    property string query: ""

    function sectionMatches(s, q) {
        if (q === "") return true
        return (s.title + " " + s.keywords).toLowerCase().indexOf(q) >= 0
    }
    readonly property string activeSection: {
        const q = query.trim().toLowerCase()
        if (q === "") return currentSection
        for (let i = 0; i < Catalog.sections.length; i++)
            if (Catalog.sections[i].id === currentSection && sectionMatches(Catalog.sections[i], q))
                return currentSection
        for (let i = 0; i < Catalog.sections.length; i++)
            if (sectionMatches(Catalog.sections[i], q))
                return Catalog.sections[i].id
        return ""
    }

    function loadSection() {
        if (activeSection === "") {
            sectionLoader.setSource("")
            return
        }
        sectionLoader.setSource(Qt.resolvedUrl(Catalog.sectionSource(activeSection)), { browser: page.browser })
    }
    onActiveSectionChanged: loadSection()
    Component.onCompleted: loadSection()

    Rectangle {
        anchors.fill: parent
        color: page.browser.bg
    }

    RowLayout {
        anchors.fill: parent
        spacing: 0

        // Navigation latérale des paramètres
        Rectangle {
            Layout.preferredWidth: 256
            Layout.fillHeight: true
            color: page.browser.side
            border.color: page.browser.hi
            border.width: 0

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 16
                spacing: 4

                RowLayout {
                    Layout.fillWidth: true
                    Layout.bottomMargin: 18
                    spacing: 12
                    Image {
                        Layout.alignment: Qt.AlignVCenter
                        Layout.preferredWidth: 46
                        Layout.preferredHeight: 27
                        source: Qt.resolvedUrl(page.browser && page.browser.dark
                            ? "../../assets/kumo-white.svg" : "../../assets/kumo-dark.svg")
                        sourceSize: Qt.size(92, 54)
                        fillMode: Image.PreserveAspectFit
                        smooth: true
                        asynchronous: false
                    }
                    Text {
                        text: "Paramètres"
                        color: page.browser.fg
                        font.pixelSize: 24
                        font.bold: true
                    }
                }

                Repeater {
                    model: Catalog.sections
                    Rectangle {
                        id: navEntry
                        required property var modelData
                        readonly property bool visibleSection: page.query.trim() === ""
                            || page.sectionMatches(modelData, page.query.trim().toLowerCase())
                        visible: visibleSection
                        Layout.fillWidth: true
                        implicitHeight: navItem.implicitHeight + (modelData.divider ? 13 : 0)
                        color: "transparent"

                        SettingsNavItem {
                            id: navItem
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.top: parent.top
                            browser: page.browser
                            icon: navEntry.modelData.icon
                            label: navEntry.modelData.title
                            selected: navEntry.modelData.id === page.currentSection
                            onClicked: {
                                page.query = ""
                                searchField.text = ""
                                page.currentSection = navEntry.modelData.id
                            }
                        }
                        Rectangle {
                            visible: navEntry.modelData.divider
                            anchors.bottom: parent.bottom
                            width: parent.width
                            height: 1
                            color: page.browser.hi
                        }
                    }
                }
                Item { Layout.fillHeight: true }
            }
        }

        // Contenu des paramètres
        ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 0

            Item {
                Layout.fillWidth: true
                Layout.preferredHeight: 78

                Rectangle {
                    anchors.centerIn: parent
                    width: Math.min(560, parent.width - 96)
                    height: 40
                    radius: 20
                    color: page.browser.pop
                    border.color: page.browser.hi
                    border.width: 1

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 14
                        anchors.rightMargin: 10
                        spacing: 8

                        IconImage {
                            name: "system-search-symbolic"
                            color: page.browser.dim
                            sourceSize: Qt.size(16, 16)
                            width: 16; height: 16
                        }
                        TextField {
                            id: searchField
                            Layout.fillWidth: true
                            background: Item {}
                            color: page.browser.fg
                            placeholderText: "Rechercher dans les paramètres"
                            placeholderTextColor: page.browser.dim
                            selectByMouse: true
                            font.pixelSize: 13
                            onTextEdited: page.query = text
                        }
                        Rectangle {
                            visible: searchField.text !== ""
                            width: 22; height: 22; radius: 11
                            color: clearMouse.containsMouse ? page.browser.hi : "transparent"
                            IconImage {
                                anchors.centerIn: parent
                                name: "edit-clear-symbolic"
                                color: page.browser.dim
                                sourceSize: Qt.size(14, 14)
                                width: 14; height: 14
                            }
                            MouseArea {
                                id: clearMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    searchField.text = ""
                                    page.query = ""
                                }
                            }
                        }
                    }
                }
            }

            Flickable {
                id: flick
                Layout.fillWidth: true
                Layout.fillHeight: true
                contentWidth: width
                contentHeight: contentCol.implicitHeight + 64
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                ScrollBar.vertical: OverlayScrollBar { policy: ScrollBar.AsNeeded }

                ColumnLayout {
                    id: contentCol
                    x: Math.max(32, (flick.width - width) / 2)
                    y: 8
                    width: Math.min(760, flick.width - 64)
                    spacing: 18

                    Loader {
                        id: sectionLoader
                        Layout.fillWidth: true
                        Layout.preferredHeight: item ? item.implicitHeight : 0
                    }

                    Text {
                        visible: page.activeSection === ""
                        Layout.fillWidth: true
                        text: "Aucun paramètre trouvé pour « " + page.query.trim() + " »"
                        color: page.browser.dim
                        font.pixelSize: 14
                        horizontalAlignment: Text.AlignHCenter
                        Layout.topMargin: 48
                    }
                }
            }
        }
    }
}

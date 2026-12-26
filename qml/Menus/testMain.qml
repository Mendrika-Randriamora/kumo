import QtQuick 2.0
import QtQuick.Window 2.0
import QtQuick.Layouts 1.0
import Menus 1.0

Window {
    id: win
    width: 1000
    height: 700
    visible: true
    color: "#1e1e1e"
    title: "Kumo — Context Menu Test"

    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        // ——— Left sidebar (tabs) ———
        Rectangle {
            width: 250
            color: "#262729"
            Layout.fillHeight: true

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 12
                spacing: 8

                Repeater {
                    model: 4
                    Rectangle {
                        id: tabRow
                        Layout.fillWidth: true
                        implicitHeight: 44
                        radius: 6
                        color: (index === 0 ? "#3b3d42" : "transparent")

                        RowLayout {
                            anchors.fill: parent
                            anchors.margins: 10
                            spacing: 10

                            Rectangle {
                                width: 12; height: 12; radius: 6
                                color: "#3584e4"
                            }

                            Text {
                                text: ["Tuta Mail", "Bandcamp", "Letterboxd", "Reddit"][index]
                                color: "#f1f1f3"
                                font.pixelSize: 13
                                Layout.fillWidth: true
                            }
                        }

                        // Right-click on a tab → TabContextMenu
                        MouseArea {
                            anchors.fill: parent
                            hoverEnabled: true
                            acceptedButtons: Qt.LeftButton | Qt.RightButton
                            onPressed: (mouse) => {
                                if (mouse.button === Qt.RightButton) {
                                    tabMenu.tabData = {
                                        id: "tab" + index,
                                        title: ["Tuta Mail", "Bandcamp", "Letterboxd", "Reddit"][index],
                                        isPinned: true,
                                        profileName: "Default",
                                        spaceName: "Personal",
                                        pinnedUrl: "https://example.com/" + index
                                    }
                                    tabMenu.openAt(mouse.screenX, mouse.screenY)
                                } else if (mouse.button === Qt.LeftButton) {
                                    console.log("Tab clicked:", ["Tuta Mail", "Bandcamp", "Letterboxd", "Reddit"][index])
                                }
                            }
                        }
                    }
                }

                // New tab button
                Rectangle {
                    id: newTabRow
                    Layout.fillWidth: true
                    implicitHeight: 44
                    radius: 6
                    color: "#323337"

                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: 10
                        spacing: 10

                        Rectangle {
                            width: 20; height: 20; radius: 5
                            color: "#3b3d42"
                            Text {
                                anchors.centerIn: parent
                                text: "+"
                                color: "#f1f1f3"
                                font.pixelSize: 15
                                font.bold: true
                            }
                        }

                        Text {
                            text: "New tab"
                            color: "#f1f1f3"
                            font.pixelSize: 13
                            Layout.fillWidth: true
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        onClicked: console.log("New tab")
                    }
                }
            }
        }

        // ——— Right main area ———
        Rectangle {
            id: mainArea
            color: "#262729"
            Layout.fillWidth: true
            Layout.fillHeight: true

            Text {
                anchors.centerIn: parent
                text: "Main area — right-click to open the page menu"
                color: "#8e9095"
                font.pixelSize: 14
            }

            // Right-click in the main area → PageContextMenu
            MouseArea {
                id: pageMouse
                anchors.fill: parent
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                onPressed: (mouse) => {
                    if (mouse.button === Qt.RightButton) {
                        pageMenu.openAt(mouse.screenX, mouse.screenY)
                    }
                }
            }
        }
    }

    // ——— Context menus (children of the window) ———
    TabContextMenu {
        id: tabMenu

        onSplitViewRequested: (tabId) => console.log("[Tab] Split View →", tabId)
        onChangeLabelRequested: (tabId) => console.log("[Tab] Change Label →", tabId)
        onUnpinTabRequested: (tabId) => console.log("[Tab] Unpin →", tabId)
        onDuplicateTabRequested: (tabId) => console.log("[Tab] Duplicate →", tabId)
        onMoveTabToSpace: (space, tabId) => console.log("[Tab] Move to space", space, "→", tabId)
        onMoveTabToPosition: (position, tabId) => console.log("[Tab] Move to position", position, "→", tabId)
        onOpenInContainerRequested: (container, tabId) => console.log("[Tab] Open in container", container, "→", tabId)
        onCloseTabRequested: (tabId) => console.log("[Tab] Close →", tabId)
        onCloseMultipleTabsRequested: (mode, tabId) => console.log("[Tab] Close multiple", mode, "→", tabId)
        onReopenClosedTabRequested: () => console.log("[Tab] Reopen closed")
        onEditPinnedUrlRequested: (tabId) => console.log("[Tab] Edit pinned URL →", tabId)
        onResetPinnedTabRequested: (tabId) => console.log("[Tab] Reset pinned →", tabId)
    }

    PageContextMenu {
        id: pageMenu

        onBackRequested: () => console.log("[Page] Back")
        onForwardRequested: () => console.log("[Page] Forward")
        onReloadRequested: () => console.log("[Page] Reload")
        onBookmarkToggled: (bookmarked) => console.log("[Page] Bookmark toggled →", bookmarked)
        onSavePageRequested: () => console.log("[Page] Save page")
        onSelectAllRequested: () => console.log("[Page] Select all")
        onScreenshotRequested: () => console.log("[Page] Screenshot")
        onInspectRequested: () => console.log("[Page] Inspect")
        onSendToMobileRequested: (device) => console.log("[Page] Send to mobile →", device)
    }
}

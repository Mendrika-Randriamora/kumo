import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

// Tab folder creation / rename dialog.
Popup {
    id: dialog
    property var browser: null
    property string mode: "create"
    property string folderId: ""
    property string workspaceId: ""
    property string targetTabId: ""
    readonly property bool canAccept: nameField.text.trim() !== ""

    modal: true
    focus: true
    closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside
    width: 380
    padding: 20
    height: col.implicitHeight + topPadding + bottomPadding
    x: browser ? Math.round((browser.width - width) / 2) : 0
    y: browser ? Math.round(Math.max(24, (browser.height - height) / 2)) : 0

    function openForCreate(wsId, tabId) {
        if (!browser)
            return
        mode = "create"
        folderId = ""
        workspaceId = wsId || browser.activeWorkspaceId
        targetTabId = tabId || ""
        nameField.text = "New folder"
        open()
        Qt.callLater(function() {
            nameField.forceActiveFocus()
            nameField.selectAll()
        })
    }

    function openForRename(id, currentName) {
        if (!browser)
            return
        mode = "rename"
        folderId = id || ""
        workspaceId = ""
        targetTabId = ""
        nameField.text = currentName || ""
        open()
        Qt.callLater(function() {
            nameField.forceActiveFocus()
            nameField.selectAll()
        })
    }

    function accept() {
        if (!browser || !canAccept)
            return
        const name = nameField.text.trim()
        close()
        if (mode === "rename")
            browser.renameFolder(folderId, name)
        else
            browser.createFolder(name, workspaceId, targetTabId)
    }

    background: Rectangle {
        color: dialog.browser ? dialog.browser.pop : "#36363a"
        radius: 14
        border.color: dialog.browser ? dialog.browser.hi : "#48484c"
        border.width: 1
    }

    contentItem: ColumnLayout {
        id: col
        spacing: 12

        Text {
            Layout.fillWidth: true
            text: dialog.mode === "rename" ? "Rename folder" : "New folder"
            color: dialog.browser ? dialog.browser.fg : "#ffffff"
            font.pixelSize: 18
            font.bold: true
        }
        Text {
            Layout.fillWidth: true
            text: dialog.mode === "rename"
                ? "Choose a new name for this folder."
                : "Choose a name for this folder."
            color: dialog.browser ? dialog.browser.dim : "#a5a5aa"
            font.pixelSize: 12
            wrapMode: Text.Wrap
        }

        TextField {
            id: nameField
            Layout.fillWidth: true
            Layout.topMargin: 2
            placeholderText: "Folder name"
            placeholderTextColor: dialog.browser ? dialog.browser.dim : "#a5a5aa"
            color: dialog.browser ? dialog.browser.fg : "#ffffff"
            font.pixelSize: 14
            selectByMouse: true
            leftPadding: 10
            rightPadding: 10
            topPadding: 8
            bottomPadding: 8
            background: Rectangle {
                color: dialog.browser ? dialog.browser.bg : "#222226"
                radius: 8
                border.color: dialog.browser ? dialog.browser.hi : "#48484c"
                border.width: 1
            }
            onAccepted: dialog.accept()
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.topMargin: 6
            spacing: 8
            Item { Layout.fillWidth: true }

            Rectangle {
                implicitWidth: cancelLabel.implicitWidth + 24
                implicitHeight: 32
                radius: 8
                color: cancelMouse.containsMouse
                    ? (dialog.browser ? dialog.browser.hi : "#48484c")
                    : "transparent"
                border.color: dialog.browser ? dialog.browser.hi : "#48484c"
                border.width: 1
                Text {
                    id: cancelLabel
                    anchors.centerIn: parent
                    text: "Cancel"
                    color: dialog.browser ? dialog.browser.fg : "#ffffff"
                    font.pixelSize: 13
                }
                MouseArea {
                    id: cancelMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: dialog.close()
                }
            }

            Rectangle {
                implicitWidth: acceptLabel.implicitWidth + 24
                implicitHeight: 32
                radius: 8
                opacity: dialog.canAccept ? 1 : 0.45
                color: dialog.browser ? dialog.browser.accent : "#3584e4"
                Text {
                    id: acceptLabel
                    anchors.centerIn: parent
                    text: dialog.mode === "rename" ? "Rename" : "Create"
                    color: "#ffffff"
                    font.pixelSize: 13
                    font.bold: true
                }
                MouseArea {
                    anchors.fill: parent
                    enabled: dialog.canAccept
                    cursorShape: Qt.PointingHandCursor
                    onClicked: dialog.accept()
                }
            }
        }
    }
}

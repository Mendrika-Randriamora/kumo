import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

// Workspace creation dialog: name + sidebar color.
Popup {
    id: dialog
    property var browser: null
    property string colorValue: ""
    readonly property var colorChoices: browser ? browser.workspaceColorChoices : []
    readonly property bool canAccept: nameField.text.trim() !== ""
    readonly property string selectedColorLabel: {
        const list = colorChoices
        for (let i = 0; i < list.length; i++) {
            if (String(list[i].value) === String(colorValue))
                return list[i].label
        }
        return colorValue
    }

    modal: true
    focus: true
    closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside
    width: 420
    padding: 20
    height: col.implicitHeight + topPadding + bottomPadding
    x: browser ? Math.round((browser.width - width) / 2) : 0
    y: browser ? Math.round(Math.max(24, (browser.height - height) / 2)) : 0

    function openForNew() {
        if (!browser)
            return
        nameField.text = browser.nextWorkspaceName()
        colorValue = browser.initialWorkspaceColor()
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
        const chosen = colorValue
        close()
        browser.createWorkspace(name, chosen)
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
            text: "New workspace"
            color: dialog.browser ? dialog.browser.fg : "#ffffff"
            font.pixelSize: 18
            font.bold: true
        }
        Text {
            Layout.fillWidth: true
            text: "Choose a name and sidebar color for this workspace."
            color: dialog.browser ? dialog.browser.dim : "#a5a5aa"
            font.pixelSize: 12
            wrapMode: Text.Wrap
        }

        Text {
            Layout.topMargin: 2
            text: "Name"
            color: dialog.browser ? dialog.browser.fg : "#ffffff"
            font.pixelSize: 13
        }
        TextField {
            id: nameField
            Layout.fillWidth: true
            placeholderText: "Workspace name"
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

        Text {
            Layout.topMargin: 2
            text: "Sidebar color"
            color: dialog.browser ? dialog.browser.fg : "#ffffff"
            font.pixelSize: 13
        }
        Flow {
            Layout.fillWidth: true
            spacing: 8
            Repeater {
                model: dialog.colorChoices
                Rectangle {
                    id: swatch
                    required property var modelData
                    readonly property bool selected: String(modelData.value) === String(dialog.colorValue)
                    width: 36
                    height: 36
                    radius: 9
                    color: modelData.color
                    border.width: selected ? 2 : 1
                    border.color: selected
                        ? (dialog.browser ? dialog.browser.accent : "#3584e4")
                        : (dialog.browser ? dialog.browser.hi : "#48484c")
                    Text {
                        anchors.centerIn: parent
                        visible: swatch.selected
                        text: "✓"
                        color: dialog.browser ? dialog.browser.fg : "#ffffff"
                        font.pixelSize: 15
                        font.bold: true
                    }
                    MouseArea {
                        id: swatchMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: dialog.colorValue = String(swatch.modelData.value)
                    }
                    ToolTip.visible: swatchMouse.containsMouse
                    ToolTip.text: swatch.modelData.label
                    ToolTip.delay: 400
                }
            }
        }
        Text {
            Layout.fillWidth: true
            text: dialog.selectedColorLabel !== ""
                ? "Selected: " + dialog.selectedColorLabel
                : "Default color"
            color: dialog.browser ? dialog.browser.dim : "#a5a5aa"
            font.pixelSize: 11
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
                implicitWidth: createLabel.implicitWidth + 24
                implicitHeight: 32
                radius: 8
                opacity: dialog.canAccept ? 1 : 0.45
                color: dialog.browser ? dialog.browser.accent : "#3584e4"
                Text {
                    id: createLabel
                    anchors.centerIn: parent
                    text: "Create"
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

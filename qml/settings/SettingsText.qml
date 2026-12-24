import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ColumnLayout {
    id: root
    property var browser
    property string title
    property string description: ""
    property string value
    property string placeholder: ""
    signal edited(string value)

    Layout.fillWidth: true
    spacing: 8

    Text {
        text: root.title
        color: root.browser.fg
        font.pixelSize: 14
    }
    Text {
        visible: root.description !== ""
        Layout.fillWidth: true
        text: root.description
        color: root.browser.dim
        font.pixelSize: 12
        wrapMode: Text.Wrap
    }
    TextField {
        Layout.fillWidth: true
        implicitHeight: 36
        leftPadding: 10; rightPadding: 10
        text: root.value
        placeholderText: root.placeholder
        placeholderTextColor: root.browser.dim
        color: root.browser.fg
        selectByMouse: true
        font.pixelSize: 13
        background: Rectangle {
            color: root.browser.bg
            radius: 8
            border.color: parent.activeFocus ? root.browser.accent : root.browser.hi
            border.width: 1
        }
        onAccepted: focus = false
        onEditingFinished: if (text.trim() !== root.value) root.edited(text.trim())
    }
}

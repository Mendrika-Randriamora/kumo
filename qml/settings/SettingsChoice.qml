import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: root
    property var browser
    property string title
    property string description: ""
    property var options: []
    property string value
    signal selected(string value)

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
    Flow {
        Layout.fillWidth: true
        spacing: 8
        Repeater {
            model: root.options
            Rectangle {
                id: chip
                required property var modelData
                readonly property bool selected: modelData.id === root.value
                width: label.implicitWidth + 26
                height: 32
                radius: 9
                color: selected ? root.browser.accent
                    : (chipMouse.containsMouse ? root.browser.hi : "transparent")
                border.color: selected ? root.browser.accent : root.browser.hi
                border.width: 1
                Text {
                    id: label
                    anchors.centerIn: parent
                    text: chip.modelData.label
                    color: chip.selected ? "#ffffff" : root.browser.fg
                    font.pixelSize: 13
                }
                MouseArea {
                    id: chipMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.selected(chip.modelData.id)
                }
            }
        }
    }
}

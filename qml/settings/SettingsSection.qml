import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: section
    property var browser
    property string title
    property string description: ""
    default property alias content: body.data

    spacing: 10

    Text {
        text: section.title
        color: section.browser.fg
        font.pixelSize: 20
        font.bold: true
    }
    Text {
        visible: section.description !== ""
        Layout.fillWidth: true
        text: section.description
        color: section.browser.dim
        font.pixelSize: 13
        wrapMode: Text.Wrap
    }
    Rectangle {
        Layout.fillWidth: true
        implicitHeight: body.implicitHeight + 8
        color: section.browser.pop
        radius: 12
        border.color: section.browser.hi
        border.width: 1

        ColumnLayout {
            id: body
            x: 4; y: 4
            width: parent.width - 8
            spacing: 0
        }
    }
}

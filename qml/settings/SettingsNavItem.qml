import QtQuick
import QtQuick.Controls.impl
import QtQuick.Layouts

Rectangle {
    id: item
    property var browser
    property string icon: ""
    property string label: ""
    property bool selected: false
    signal clicked()

    implicitHeight: 38
    radius: 8
    color: selected ? browser.hi : (navMouse.containsMouse ? browser.hi : "transparent")

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 10; anchors.rightMargin: 10
        spacing: 12
        IconImage {
            visible: item.icon !== ""
            name: item.icon
            color: item.browser.fg
            sourceSize: Qt.size(16, 16)
            width: 16; height: 16
        }
        Text {
            Layout.fillWidth: true
            text: item.label
            color: item.browser.fg
            font.pixelSize: 13
            elide: Text.ElideRight
        }
    }
    MouseArea {
        id: navMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: item.clicked()
    }
}

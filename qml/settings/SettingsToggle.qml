import QtQuick
import QtQuick.Layouts

RowLayout {
    id: root
    property var browser
    property string title
    property string description: ""
    property bool checked
    signal toggled(bool checked)

    Layout.fillWidth: true
    spacing: 16

    ColumnLayout {
        Layout.fillWidth: true
        spacing: 2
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
    }

    Rectangle {
        width: 44; height: 24; radius: 12
        color: root.checked ? root.browser.accent : root.browser.hi
        Rectangle {
            width: 18; height: 18; radius: 9
            color: "#ffffff"
            anchors.verticalCenter: parent.verticalCenter
            x: root.checked ? parent.width - width - 3 : 3
            Behavior on x { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
        }
        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: root.toggled(!root.checked)
        }
    }
}

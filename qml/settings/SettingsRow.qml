import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: row
    property var browser
    property bool divider: true
    default property alias content: inner.data

    Layout.fillWidth: true
    spacing: 0

    ColumnLayout {
        id: inner
        Layout.fillWidth: true
        Layout.leftMargin: 16
        Layout.rightMargin: 16
        Layout.topMargin: 12
        Layout.bottomMargin: 12
        spacing: 4
    }
    Rectangle {
        visible: row.divider
        Layout.fillWidth: true
        Layout.preferredHeight: visible ? 1 : 0
        color: row.browser ? row.browser.hi : "transparent"
    }
}

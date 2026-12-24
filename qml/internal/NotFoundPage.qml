import QtQuick
import QtQuick.Layouts

Rectangle {
    id: page
    property var browser

    color: browser ? browser.bg : "#222226"

    ColumnLayout {
        anchors.centerIn: parent
        spacing: 12

        Text {
            Layout.alignment: Qt.AlignHCenter
            text: "Page Kumo introuvable"
            color: page.browser ? page.browser.fg : "#ffffff"
            font.pixelSize: 26
            font.bold: true
        }
        Text {
            Layout.alignment: Qt.AlignHCenter
            text: "Cette adresse interne n’existe pas."
            color: page.browser ? page.browser.dim : "#a5a5aa"
            font.pixelSize: 13
        }
        Rectangle {
            Layout.alignment: Qt.AlignHCenter
            Layout.preferredWidth: settingsLabel.implicitWidth + 28
            Layout.preferredHeight: 34
            radius: 9
            color: btnMouse.containsMouse ? page.browser.hi : page.browser.pop
            border.color: page.browser.hi
            border.width: 1
            Text {
                id: settingsLabel
                anchors.centerIn: parent
                text: "Ouvrir les paramètres"
                color: page.browser.fg
                font.pixelSize: 13
            }
            MouseArea {
                id: btnMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: page.browser.go("kumo://settings", false)
            }
        }
    }
}

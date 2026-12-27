import QtQuick 2.0
import Menus 1.0

ContextMenuPopup {
    id: root

    Theme {
        id: theme
    }

    property string folderId: ""
    property string folderName: ""

    signal renameRequested(string folderId)
    signal deleteRequested(string folderId)

    contentItem: Column {
        id: col
        spacing: 0

        ContextMenuItem {
            text: root.folderName !== "" ? root.folderName : "Folder"
            header: true
        }
        ContextMenuItem {
            text: "<u>R</u>ename Folder"
            onClicked: {
                root.close()
                root.renameRequested(root.folderId)
            }
        }
        ContextMenuItem {
            text: "<u>D</u>elete Folder"
            onClicked: {
                root.close()
                root.deleteRequested(root.folderId)
            }
        }
    }
}

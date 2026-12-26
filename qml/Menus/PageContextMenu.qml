import QtQuick
import Menus 1.0

ContextMenuPopup {
    id: root

    Theme {
        id: theme
    }

    // Context data from QWebEngineContextMenuRequest
    property var data: ({})
    property bool speechActive: false
    property real itemWidth: 230

    function syncItemWidth() {
        let maxW = 230
        for (let i = 0; i < col.children.length; i++) {
            const child = col.children[i]
            if (!child.visible || typeof child.requiredWidth !== "number")
                continue
            if (child.requiredWidth > maxW)
                maxW = Math.ceil(child.requiredWidth)
        }
        itemWidth = maxW
    }
    onDataChanged: {
        syncItemWidth()
        Qt.callLater(root.syncItemWidth)
    }
    onSpeechActiveChanged: syncItemWidth()
    onAboutToShow: {
        syncItemWidth()
        Qt.callLater(root.syncItemWidth)
    }

    readonly property var ctx: data || ({})
    readonly property bool internal: !!ctx.internal
    readonly property string pageUrl: ctx.pageUrl ? String(ctx.pageUrl) : ""
    readonly property string linkUrl: ctx.linkUrl ? String(ctx.linkUrl) : ""
    readonly property string mediaUrl: ctx.mediaUrl ? String(ctx.mediaUrl) : ""
    readonly property string selectedText: ctx.selectedText ? String(ctx.selectedText) : ""
    readonly property bool hasSelection: selectedText.trim() !== ""
    readonly property bool editable: !!ctx.isContentEditable
    readonly property int mediaType: Number(ctx.mediaType || 0)
    readonly property int mediaFlags: Number(ctx.mediaFlags || 0)
    readonly property int editFlags: Number(ctx.editFlags || 0)
    readonly property bool hasLink: linkUrl !== ""
    readonly property bool isImage: mediaType === 1 && mediaUrl !== ""
    readonly property bool isVideo: mediaType === 2
    readonly property bool isAudio: mediaType === 3
    readonly property bool hasMedia: isVideo || isAudio
    readonly property bool canGoBack: !!ctx.canGoBack
    readonly property bool canGoForward: !!ctx.canGoForward

    // Grouping of visible sections based on the click context.
    readonly property bool showEditable: editable
    readonly property bool showSelection: hasSelection && !editable
    readonly property bool showLink: hasLink
    readonly property bool showImage: isImage
    readonly property bool showMedia: hasMedia
    readonly property bool showNavigation: true
    readonly property bool showWebTools: !internal

    // Media flags (QWebEngineContextMenuRequest::MediaFlag)
    readonly property bool mediaPaused: (mediaFlags & 2) !== 0
    readonly property bool mediaMuted: (mediaFlags & 4) !== 0
    readonly property bool mediaLoop: (mediaFlags & 8) !== 0
    readonly property bool mediaCanSave: (mediaFlags & 16) !== 0
    readonly property bool mediaControls: (mediaFlags & 128) !== 0

    // Edit flags (QWebEngineContextMenuRequest::EditFlag)
    readonly property bool canUndo: (editFlags & 1) !== 0
    readonly property bool canRedo: (editFlags & 2) !== 0
    readonly property bool canCut: (editFlags & 4) !== 0
    readonly property bool canCopy: (editFlags & 8) !== 0
    readonly property bool canPaste: (editFlags & 16) !== 0
    readonly property bool canDelete: (editFlags & 32) !== 0
    readonly property bool canSelectAll: (editFlags & 64) !== 0

    readonly property string pageLanguage: {
        const raw = String(ctx.pageLanguage || "").toLowerCase()
        const match = /^([a-z]{2})/.exec(raw)
        return match ? match[1] : ""
    }
    readonly property string translateTargetCode: pageLanguage === "fr" ? "en" : "fr"
    readonly property string translateLabel: "Translate to " + (translateTargetCode === "en" ? "English" : "French")

    readonly property string searchEngineName: ctx.searchEngineName ? String(ctx.searchEngineName) : "Google"
    readonly property string selectionPreview: {
        const clean = selectedText.replace(/\s+/g, " ").trim()
        return clean.length > 24 ? clean.slice(0, 23) + "…" : clean
    }
    readonly property string searchSelectionLabel: "Search \"" + selectionPreview + "\" on " + searchEngineName
    readonly property string playPauseLabel: mediaPaused ? "Play" : "Pause"
    readonly property string muteLabel: mediaMuted ? "Unmute" : "Mute"
    readonly property string controlsLabel: mediaControls ? "Hide controls" : "Show controls"
    readonly property string mediaSaveLabel: isVideo ? "Save video as..." : "Save audio as..."
    readonly property string mediaCopyLabel: isVideo ? "Copy video address" : "Copy audio address"

    // —— Signals ———
    signal backRequested()
    signal forwardRequested()
    signal reloadRequested()
    signal savePageRequested()
    signal printPageRequested()
    signal castRequested()
    signal translateRequested(string targetCode)
    signal viewSourceRequested()
    signal inspectRequested()

    signal copySelectionRequested()
    signal searchSelectionRequested(string text)
    signal readAloudRequested(string text)
    signal copySelectionLinkRequested(string text)

    signal openLinkInNewTabRequested(string url)
    signal openLinkInNewWindowRequested(string url)
    signal openLinkInPrivateWindowRequested(string url)
    signal copyLinkUrlRequested(string url)
    signal saveLinkRequested(string url)

    signal openImageInNewTabRequested(string url)
    signal saveImageRequested(string url)
    signal copyImageRequested()
    signal copyImageUrlRequested(string url)
    signal searchImageRequested(string url)

    signal toggleMediaPlayRequested()
    signal toggleMediaMuteRequested()
    signal toggleMediaLoopRequested()
    signal toggleMediaControlsRequested()
    signal togglePictureInPictureRequested(string url)
    signal saveMediaRequested(string url)
    signal copyMediaUrlRequested(string url)

    signal undoRequested()
    signal redoRequested()
    signal cutRequested()
    signal copyRequested()
    signal pasteRequested()
    signal deleteRequested()
    signal selectAllRequested()

    // Legacy signals kept for compatibility with existing menus
    signal bookmarkToggled(bool bookmarked)
    signal screenshotRequested()
    signal sendToMobileRequested(string device)

    // Menu row whose width adapts to the text and fills the menu.
    component PageAction: ContextMenuItem {
        id: action
        width: root.itemWidth
        readonly property real requiredWidth: Math.max(230,
            theme.spacingH * 2
            + labelMeasure.implicitWidth
            + (action.shortcut !== "" ? theme.spacingH + shortcutMeasure.implicitWidth : 0)
            + (action.chevron ? theme.spacingH + 10 : 0)
            + (action.badge !== "" ? 44 + theme.spacingH : 0))
        implicitWidth: requiredWidth

        Text {
            id: labelMeasure
            visible: false
            text: action.text.replace(/<[^>]*>/g, "")
            font.pixelSize: theme.fontSize
        }
        Text {
            id: shortcutMeasure
            visible: false
            text: action.shortcut
            font.pixelSize: theme.fontSizeSmall
        }
    }

    component MenuSeparator: Item {
        width: root.itemWidth
        implicitWidth: 1
        implicitHeight: 9

        Rectangle {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.leftMargin: theme.spacingH
            anchors.rightMargin: theme.spacingH
            anchors.verticalCenter: parent.verticalCenter
            height: 1
            color: theme.separator
        }
    }

    contentItem: Column {
        id: col
        spacing: 0

        // ——— Editing (text field / editable content) ———
        PageAction {
            text: "Undo"
            shortcut: "Ctrl+Z"
            visible: root.showEditable
            menuEnabled: root.canUndo
            onClicked: { root.close(); root.undoRequested() }
        }
        PageAction {
            text: "Redo"
            shortcut: "Ctrl+Y"
            visible: root.showEditable
            menuEnabled: root.canRedo
            onClicked: { root.close(); root.redoRequested() }
        }
        PageAction {
            text: "Cut"
            shortcut: "Ctrl+X"
            visible: root.showEditable
            menuEnabled: root.canCut
            onClicked: { root.close(); root.cutRequested() }
        }
        PageAction {
            text: "Copy"
            shortcut: "Ctrl+C"
            visible: root.showEditable
            menuEnabled: root.canCopy
            onClicked: { root.close(); root.copyRequested() }
        }
        PageAction {
            text: "Paste"
            shortcut: "Ctrl+V"
            visible: root.showEditable
            menuEnabled: root.canPaste
            onClicked: { root.close(); root.pasteRequested() }
        }
        PageAction {
            text: "Delete"
            shortcut: "Del"
            visible: root.showEditable
            menuEnabled: root.canDelete
            onClicked: { root.close(); root.deleteRequested() }
        }
        PageAction {
            text: "Select all"
            shortcut: "Ctrl+A"
            visible: root.showEditable
            menuEnabled: root.canSelectAll
            onClicked: { root.close(); root.selectAllRequested() }
        }

        MenuSeparator {
            visible: root.showEditable
                && (root.showSelection || root.showLink || root.showImage || root.showMedia)
        }

        // ——— Selected text ———
        PageAction {
            text: "Copy"
            shortcut: "Ctrl+C"
            visible: root.showSelection
            onClicked: { root.close(); root.copySelectionRequested() }
        }
        PageAction {
            text: root.searchSelectionLabel
            visible: root.showSelection
            onClicked: { root.close(); root.searchSelectionRequested(root.selectedText) }
        }
        PageAction {
            text: root.speechActive ? "Stop reading" : "Read aloud"
            visible: root.showSelection
            onClicked: { root.close(); root.readAloudRequested(root.selectedText) }
        }
        PageAction {
            text: "Copy link to selection"
            visible: root.showSelection
            onClicked: { root.close(); root.copySelectionLinkRequested(root.selectedText) }
        }

        MenuSeparator {
            visible: root.showSelection && (root.showLink || root.showImage || root.showMedia)
        }

        // ——— Link ———
        PageAction {
            text: "Open link in new tab"
            visible: root.showLink
            onClicked: { root.close(); root.openLinkInNewTabRequested(root.linkUrl) }
        }
        PageAction {
            text: "Open link in new window"
            visible: root.showLink
            onClicked: { root.close(); root.openLinkInNewWindowRequested(root.linkUrl) }
        }
        PageAction {
            text: "Open link in private window"
            visible: root.showLink
            onClicked: { root.close(); root.openLinkInPrivateWindowRequested(root.linkUrl) }
        }
        MenuSeparator {
            visible: root.showLink
        }
        PageAction {
            text: "Copy link address"
            visible: root.showLink
            onClicked: { root.close(); root.copyLinkUrlRequested(root.linkUrl) }
        }
        PageAction {
            text: "Save link as..."
            visible: root.showLink
            onClicked: { root.close(); root.saveLinkRequested(root.linkUrl) }
        }

        MenuSeparator {
            visible: root.showLink && (root.showImage || root.showMedia)
        }

        // ——— Image ———
        PageAction {
            text: "Open image in new tab"
            visible: root.showImage
            onClicked: { root.close(); root.openImageInNewTabRequested(root.mediaUrl) }
        }
        PageAction {
            text: "Save image as..."
            visible: root.showImage
            onClicked: { root.close(); root.saveImageRequested(root.mediaUrl) }
        }
        PageAction {
            text: "Copy image"
            visible: root.showImage
            onClicked: { root.close(); root.copyImageRequested() }
        }
        PageAction {
            text: "Copy image address"
            visible: root.showImage
            onClicked: { root.close(); root.copyImageUrlRequested(root.mediaUrl) }
        }
        MenuSeparator {
            visible: root.showImage
        }
        PageAction {
            text: "Search image with Google Lens"
            visible: root.showImage
            onClicked: { root.close(); root.searchImageRequested(root.mediaUrl) }
        }

        MenuSeparator {
            visible: root.showImage && root.showMedia
        }

        // ——— Video / Audio ———
        PageAction {
            text: root.playPauseLabel
            visible: root.showMedia
            onClicked: { root.close(); root.toggleMediaPlayRequested() }
        }
        PageAction {
            text: root.muteLabel
            visible: root.showMedia
            onClicked: { root.close(); root.toggleMediaMuteRequested() }
        }
        PageAction {
            text: "Loop"
            checked: root.mediaLoop
            visible: root.showMedia
            onClicked: { root.close(); root.toggleMediaLoopRequested() }
        }
        PageAction {
            text: root.controlsLabel
            visible: root.showMedia
            onClicked: { root.close(); root.toggleMediaControlsRequested() }
        }
        PageAction {
            text: "Picture-in-Picture"
            visible: root.showMedia && root.isVideo
            onClicked: { root.close(); root.togglePictureInPictureRequested(root.mediaUrl) }
        }
        MenuSeparator {
            visible: root.showMedia
        }
        PageAction {
            text: root.mediaSaveLabel
            visible: root.showMedia
            menuEnabled: root.mediaUrl !== "" && (root.mediaCanSave || root.mediaFlags === 0)
            onClicked: { root.close(); root.saveMediaRequested(root.mediaUrl) }
        }
        PageAction {
            text: root.mediaCopyLabel
            visible: root.showMedia
            menuEnabled: root.mediaUrl !== ""
            onClicked: { root.close(); root.copyMediaUrlRequested(root.mediaUrl) }
        }

        // ——— Navigation & page actions ———
        MenuSeparator {
            visible: root.showEditable || root.showSelection || root.showLink
                || root.showImage || root.showMedia
        }
        PageAction {
            text: "Back"
            shortcut: "Alt+←"
            visible: root.showNavigation
            menuEnabled: root.canGoBack
            onClicked: { root.close(); root.backRequested() }
        }
        PageAction {
            text: "Forward"
            shortcut: "Alt+→"
            visible: root.showNavigation
            menuEnabled: root.canGoForward
            onClicked: { root.close(); root.forwardRequested() }
        }
        PageAction {
            text: "Reload"
            shortcut: "Ctrl+R"
            visible: root.showNavigation
            onClicked: { root.close(); root.reloadRequested() }
        }

        MenuSeparator {
            visible: root.showWebTools
        }
        PageAction {
            text: "Save page as..."
            visible: root.showWebTools
            onClicked: { root.close(); root.savePageRequested() }
        }
        PageAction {
            text: "Print..."
            visible: root.showWebTools
            onClicked: { root.close(); root.printPageRequested() }
        }
        PageAction {
            text: "Cast..."
            visible: root.showWebTools
            onClicked: { root.close(); root.castRequested() }
        }
        PageAction {
            text: root.translateLabel
            visible: root.showWebTools
            onClicked: { root.close(); root.translateRequested(root.translateTargetCode) }
        }
        MenuSeparator {
            visible: root.showWebTools
        }
        PageAction {
            text: "View page source"
            visible: root.showWebTools
            onClicked: { root.close(); root.viewSourceRequested() }
        }
        PageAction {
            text: "Inspect"
            visible: root.showWebTools
            onClicked: { root.close(); root.inspectRequested() }
        }
    }
}

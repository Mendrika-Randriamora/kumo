import QtQuick
import Menus 1.0

ContextMenuPopup {
    id: root

    Theme {
        id: theme
    }

    // Données du contexte issues de QWebEngineContextMenuRequest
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

    // Regroupement des sections visibles selon le contexte du clic.
    readonly property bool showEditable: editable
    readonly property bool showSelection: hasSelection && !editable
    readonly property bool showLink: hasLink
    readonly property bool showImage: isImage
    readonly property bool showMedia: hasMedia
    readonly property bool showNavigation: true
    readonly property bool showWebTools: !internal

    // Drapeaux média (QWebEngineContextMenuRequest::MediaFlag)
    readonly property bool mediaPaused: (mediaFlags & 2) !== 0
    readonly property bool mediaMuted: (mediaFlags & 4) !== 0
    readonly property bool mediaLoop: (mediaFlags & 8) !== 0
    readonly property bool mediaCanSave: (mediaFlags & 16) !== 0
    readonly property bool mediaControls: (mediaFlags & 128) !== 0

    // Drapeaux d'édition (QWebEngineContextMenuRequest::EditFlag)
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
    readonly property string translateLabel: "Traduire en " + (translateTargetCode === "en" ? "anglais" : "français")

    readonly property string searchEngineName: ctx.searchEngineName ? String(ctx.searchEngineName) : "Google"
    readonly property string selectionPreview: {
        const clean = selectedText.replace(/\s+/g, " ").trim()
        return clean.length > 24 ? clean.slice(0, 23) + "…" : clean
    }
    readonly property string searchSelectionLabel: "Rechercher « " + selectionPreview + " » sur " + searchEngineName
    readonly property string playPauseLabel: mediaPaused ? "Lire" : "Pause"
    readonly property string muteLabel: mediaMuted ? "Réactiver le son" : "Couper le son"
    readonly property string controlsLabel: mediaControls ? "Masquer les commandes" : "Afficher les commandes"
    readonly property string mediaSaveLabel: isVideo ? "Enregistrer la vidéo sous..." : "Enregistrer l’audio sous..."
    readonly property string mediaCopyLabel: isVideo ? "Copier l’adresse de la vidéo" : "Copier l’adresse de l’audio"

    // —— Signaux ———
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

    // Anciens signaux conservés pour la compatibilité des menus existants
    signal bookmarkToggled(bool bookmarked)
    signal screenshotRequested()
    signal sendToMobileRequested(string device)

    // Ligne de menu dont la largeur s'adapte au texte et remplit le menu.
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

        // ——— Édition (champ de saisie / contenu éditable) ———
        PageAction {
            text: "Annuler"
            shortcut: "Ctrl+Z"
            visible: root.showEditable
            menuEnabled: root.canUndo
            onClicked: { root.close(); root.undoRequested() }
        }
        PageAction {
            text: "Rétablir"
            shortcut: "Ctrl+Y"
            visible: root.showEditable
            menuEnabled: root.canRedo
            onClicked: { root.close(); root.redoRequested() }
        }
        PageAction {
            text: "Couper"
            shortcut: "Ctrl+X"
            visible: root.showEditable
            menuEnabled: root.canCut
            onClicked: { root.close(); root.cutRequested() }
        }
        PageAction {
            text: "Copier"
            shortcut: "Ctrl+C"
            visible: root.showEditable
            menuEnabled: root.canCopy
            onClicked: { root.close(); root.copyRequested() }
        }
        PageAction {
            text: "Coller"
            shortcut: "Ctrl+V"
            visible: root.showEditable
            menuEnabled: root.canPaste
            onClicked: { root.close(); root.pasteRequested() }
        }
        PageAction {
            text: "Supprimer"
            shortcut: "Suppr"
            visible: root.showEditable
            menuEnabled: root.canDelete
            onClicked: { root.close(); root.deleteRequested() }
        }
        PageAction {
            text: "Tout sélectionner"
            shortcut: "Ctrl+A"
            visible: root.showEditable
            menuEnabled: root.canSelectAll
            onClicked: { root.close(); root.selectAllRequested() }
        }

        MenuSeparator {
            visible: root.showEditable
                && (root.showSelection || root.showLink || root.showImage || root.showMedia)
        }

        // ——— Texte sélectionné ———
        PageAction {
            text: "Copier"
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
            text: root.speechActive ? "Arrêter la lecture" : "Lire à voix haute"
            visible: root.showSelection
            onClicked: { root.close(); root.readAloudRequested(root.selectedText) }
        }
        PageAction {
            text: "Copier le lien vers la sélection"
            visible: root.showSelection
            onClicked: { root.close(); root.copySelectionLinkRequested(root.selectedText) }
        }

        MenuSeparator {
            visible: root.showSelection && (root.showLink || root.showImage || root.showMedia)
        }

        // ——— Lien ———
        PageAction {
            text: "Ouvrir le lien dans un nouvel onglet"
            visible: root.showLink
            onClicked: { root.close(); root.openLinkInNewTabRequested(root.linkUrl) }
        }
        PageAction {
            text: "Ouvrir le lien dans une nouvelle fenêtre"
            visible: root.showLink
            onClicked: { root.close(); root.openLinkInNewWindowRequested(root.linkUrl) }
        }
        PageAction {
            text: "Ouvrir le lien dans une fenêtre privée"
            visible: root.showLink
            onClicked: { root.close(); root.openLinkInPrivateWindowRequested(root.linkUrl) }
        }
        MenuSeparator {
            visible: root.showLink
        }
        PageAction {
            text: "Copier l’adresse du lien"
            visible: root.showLink
            onClicked: { root.close(); root.copyLinkUrlRequested(root.linkUrl) }
        }
        PageAction {
            text: "Enregistrer le lien sous..."
            visible: root.showLink
            onClicked: { root.close(); root.saveLinkRequested(root.linkUrl) }
        }

        MenuSeparator {
            visible: root.showLink && (root.showImage || root.showMedia)
        }

        // ——— Image ———
        PageAction {
            text: "Ouvrir l’image dans un nouvel onglet"
            visible: root.showImage
            onClicked: { root.close(); root.openImageInNewTabRequested(root.mediaUrl) }
        }
        PageAction {
            text: "Enregistrer l’image sous..."
            visible: root.showImage
            onClicked: { root.close(); root.saveImageRequested(root.mediaUrl) }
        }
        PageAction {
            text: "Copier l’image"
            visible: root.showImage
            onClicked: { root.close(); root.copyImageRequested() }
        }
        PageAction {
            text: "Copier l’adresse de l’image"
            visible: root.showImage
            onClicked: { root.close(); root.copyImageUrlRequested(root.mediaUrl) }
        }
        MenuSeparator {
            visible: root.showImage
        }
        PageAction {
            text: "Rechercher l’image avec Google Lens"
            visible: root.showImage
            onClicked: { root.close(); root.searchImageRequested(root.mediaUrl) }
        }

        MenuSeparator {
            visible: root.showImage && root.showMedia
        }

        // ——— Vidéo / Audio ———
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
            text: "Lire en boucle"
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
            text: "Image dans l’image (Picture-in-Picture)"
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

        // ——— Navigation & actions de la page ———
        MenuSeparator {
            visible: root.showEditable || root.showSelection || root.showLink
                || root.showImage || root.showMedia
        }
        PageAction {
            text: "Retour"
            shortcut: "Alt+←"
            visible: root.showNavigation
            menuEnabled: root.canGoBack
            onClicked: { root.close(); root.backRequested() }
        }
        PageAction {
            text: "Suivant"
            shortcut: "Alt+→"
            visible: root.showNavigation
            menuEnabled: root.canGoForward
            onClicked: { root.close(); root.forwardRequested() }
        }
        PageAction {
            text: "Actualiser"
            shortcut: "Ctrl+R"
            visible: root.showNavigation
            onClicked: { root.close(); root.reloadRequested() }
        }

        MenuSeparator {
            visible: root.showWebTools
        }
        PageAction {
            text: "Enregistrer sous..."
            visible: root.showWebTools
            onClicked: { root.close(); root.savePageRequested() }
        }
        PageAction {
            text: "Imprimer..."
            visible: root.showWebTools
            onClicked: { root.close(); root.printPageRequested() }
        }
        PageAction {
            text: "Caster..."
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
            text: "Afficher le code source de la page"
            visible: root.showWebTools
            onClicked: { root.close(); root.viewSourceRequested() }
        }
        PageAction {
            text: "Inspecter"
            visible: root.showWebTools
            onClicked: { root.close(); root.inspectRequested() }
        }
    }
}

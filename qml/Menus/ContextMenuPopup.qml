import QtQuick
import QtQuick.Controls
import Menus 1.0

Popup {
    id: root

    modal: true
    focus: true
    closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside

    // Desired position (passed to openAt)
    property real desiredX: 0
    property real desiredY: 0

    Theme {
        id: theme
    }

    background: Rectangle {
        color: theme.bg
        border.color: theme.border
        border.width: 1
        radius: theme.menuRadius
        layer.enabled: true

        // Keyboard close (Escape) — on the background because Popup is not an Item
        Keys.onPressed: (event) => {
            if (event.key === Qt.Key_Escape) {
                root.close()
                event.accepted = true
            }
        }
    }

    /// Window coordinates origin of the Popup's parent item.
    /// A Popup nested in another Popup is attached to the contentItem of
    /// the latter: its x/y are therefore relative to that parent, not the window.
    function parentOrigin() {
        if (root.parent && typeof root.parent.mapToItem === "function") {
            const p = root.parent.mapToItem(null, 0, 0)
            return { x: p.x, y: p.y }
        }
        return { x: 0, y: 0 }
    }

    function windowSize() {
        const overlay = Overlay.overlay
        if (overlay && overlay.width > 0 && overlay.height > 0)
            return { width: overlay.width, height: overlay.height }
        if (root.parent && root.parent.width !== undefined)
            return { width: root.parent.width, height: root.parent.height }
        return { width: 0, height: 0 }
    }

    /// Position of the menu in window coordinates.
    function sceneX() { return parentOrigin().x + root.x }
    function sceneY() { return parentOrigin().y + root.y }

    /// Places the menu at position (x, y) expressed in window coordinates,
    /// clamping it to avoid overflowing outside the window.
    function applyPosition(x, y) {
        const origin = parentOrigin()
        const win = windowSize()
        const w = root.width > 0 ? root.width : root.implicitWidth
        const h = root.height > 0 ? root.height : root.implicitHeight

        let sx = Number.isFinite(x) ? x : 0
        let sy = Number.isFinite(y) ? y : 0

        if (win.width > 0) {
            const maxX = Math.max(0, win.width - w)
            sx = Math.max(0, Math.min(sx, maxX))
        }
        if (win.height > 0) {
            const maxY = Math.max(0, win.height - h)
            sy = Math.max(0, Math.min(sy, maxY))
        }

        root.x = sx - origin.x
        root.y = sy - origin.y
    }

    /// Opens the menu at cursor position (x, y) (window coordinates).
    function openAt(x, y) {
        const px = Number.isFinite(x) ? x : 0
        const py = Number.isFinite(y) ? y : 0
        root.desiredX = px
        root.desiredY = py
        applyPosition(px, py)
        root.open()
    }

    /// Opens a submenu next to the parent menu, vertically aligned with
    /// the entry that triggered it. Flips left if there is not enough room.
    function openNextTo(anchorItem, parentMenu, preferRight) {
        const anchor = anchorItem.mapToItem(null, 0, 0)
        const win = windowSize()
        const w = root.width > 0 ? root.width : root.implicitWidth
        const gap = 2

        const parentLeft = parentMenu.sceneX()
        const parentRight = parentLeft + parentMenu.width
        const rightX = parentRight + gap
        const leftX = parentLeft - w - gap

        let x = preferRight === false ? leftX : rightX
        if (win.width > 0) {
            if (preferRight === false) {
                if (x < 0 && rightX + w <= win.width)
                    x = rightX
            } else {
                if (x + w > win.width && leftX >= 0)
                    x = leftX
            }
        }

        // Aligned to the top of the triggering entry; if the submenu
        // overflows at the bottom, align it to the bottom of that entry.
        const h = root.height > 0 ? root.height : root.implicitHeight
        let y = anchor.y
        if (win.height > 0 && y + h > win.height) {
            const aboveY = anchor.y + anchorItem.height - h
            if (aboveY >= 0)
                y = aboveY
        }
        openAt(x, y)
    }

    function clampPosition() {
        applyPosition(root.desiredX, root.desiredY)
    }

    onOpened: {
        // Wait for the content layout to be computed before clamping
        clampTimer.restart()
    }

    Timer {
        id: clampTimer
        interval: 0
        repeat: false
        onTriggered: root.clampPosition()
    }
}

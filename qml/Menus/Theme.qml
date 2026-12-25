import QtQuick 2.0

QtObject {
    // —— Couleurs (thème sombre) ——
    readonly property color bg: "#262729"
    readonly property color bgAlt: "#2b2c2f"
    readonly property color border: "#3a3c40"
    readonly property color hover: "#3b3d42"
    readonly property color headerBg: "#323337"
    readonly property color text: "#f1f1f3"
    readonly property color textDim: "#8e9095"
    readonly property color separator: "#383a3e"
    readonly property color chevron: "#a1a3a8"
    readonly property color badgeBg: "#404247"
    readonly property color badgeText: "#f1f1f3"
    readonly property color disabledText: "#8e9095"

    // —— Rayons ——
    readonly property int menuRadius: 10
    readonly property int itemRadius: 6
    readonly property int headerRadius: 8
    readonly property int badgeRadius: 8

    // —— Espacements ——
    readonly property int spacingV: 6
    readonly property int spacingH: 8
    readonly property int padding: 10
    readonly property int itemHeight: 36
    readonly property int headerHeight: 34

    // —— Tailles de police ——
    readonly property int fontSize: 13
    readonly property int fontSizeSmall: 11
    readonly property int fontSizeHeader: 12
}

pragma Singleton
import QtQuick
import qtbase

QtObject {
    readonly property color fgColor: "#1D2129"
    readonly property color mutedColor: "#86909C"
    readonly property color borderColor: "#E8E8E8"
    readonly property color dialogBg: "#FFFFFF"
    readonly property color overlayDim: "#59000000"
    readonly property real iconStrokeWidth: 1.75
    readonly property int dialogRadius: 8

    readonly property color workspaceBgDark: "#2a2a2a"
    readonly property color workspacePanelBg: "#333333"
    readonly property color workspaceTabActive: "#7a3838"
    readonly property color workspaceTabInactive: "#4a4a4a"
    readonly property color workspaceBorder: "#1a1a1a"
    readonly property color workspaceTextPrimary: "#f0f0f0"
    readonly property color workspaceTextMuted: "#b8b8b8"
}

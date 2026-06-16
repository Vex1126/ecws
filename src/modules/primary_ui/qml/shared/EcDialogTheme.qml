pragma Singleton
import QtQuick
import qtbase

QtObject {
    readonly property color fgColor: Theme.textPrimary || "#1D2129"
    readonly property color mutedColor: Theme.textSecondary || "#64748B"
    readonly property color borderColor: Theme.borderColor || "#E2E8F0"
    readonly property color dialogBg: Theme.backgroundColor || "#FFFFFF"
    readonly property color mutedHeaderBg: "#F8FAFC"
    readonly property color selectedRowBg: Qt.rgba(37 / 255, 99 / 255, 235 / 255, 0.2)
    readonly property color hoverRowBg: Qt.rgba(241 / 255, 245 / 255, 249 / 255, 0.3)
    readonly property color virtualPanelBg: Qt.rgba(241 / 255, 245 / 255, 249 / 255, 0.2)
    readonly property color overlayDimHeavy: "#80000000"
    readonly property color primaryColor: Theme.inesaPrimaryBlue
    readonly property color primaryHover: "#1A5A93"
    readonly property color successColor: Theme.successColor || "#22C55E"
    readonly property real iconStrokeWidth: 1.75
    readonly property int dialogRadius: 8
}

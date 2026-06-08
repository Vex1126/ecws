pragma ComponentBehavior: Bound

import QtQuick
import qtbase

/** Circuit editor chrome — light default; set darkTheme for EIS workspace dark shell. */
QtObject {
    id: root

    property bool darkTheme: false

    /** Scale node/font sizes on 125%/150% displays (Phase 10.3). */
    readonly property real uiScale: Math.min(1.5, Math.max(1.0, Screen.devicePixelRatio))

    readonly property color windowBg: darkTheme ? "#2a2a2e" : "#FFFFFF"
    readonly property color panelBg: darkTheme ? "#333338" : (Theme.inesaHomeContentBg || "#F3F5F8")
    readonly property color canvasBg: darkTheme ? "#1e1e22" : "#FFFFFF"
    readonly property color border: darkTheme ? "#1a1a1a" : (Theme.borderColor || "#DCE3EB")
    readonly property color text: darkTheme ? "#f0f0f0" : (Theme.textPrimary || "#1F2937")
    readonly property color textDim: darkTheme ? "#b8b8b8" : (Theme.textSecondary || "#64748B")
    readonly property color textMuted: darkTheme ? "#9ca3af" : (Theme.textDisabled || "#94A3B8")
    readonly property color accent: Theme.inesaPrimaryBlue || "#2563EB"
    readonly property color ok: darkTheme ? "#4ade80" : (Theme.successColor || "#059669")
    readonly property color warn: darkTheme ? "#fbbf24" : "#B45309"
    readonly property color error: darkTheme ? "#f87171" : (Theme.errorColor || "#B91C1C")
    readonly property int radius: Theme.radiusSmall || 4
    readonly property int radiusMedium: Theme.radiusMedium || 8
    readonly property int fontTitle: Math.round(16 * uiScale)
    readonly property int fontSubtitle: Math.round(14 * uiScale)
    readonly property int fontBody: Math.round(12 * uiScale)
    readonly property int fontSmall: Math.round(11 * uiScale)
    readonly property int fontTiny: Math.round(10 * uiScale)
    readonly property int rowHeight: Math.round(26 * uiScale)
    /** Element palette — fixed compact size (do not scale row height with DPR). */
    readonly property int paletteFontSize: 10
    readonly property int paletteRowHeight: 22
    readonly property int buttonHeight: Math.round(28 * uiScale)
    readonly property int actionButtonHeight: Math.round(32 * uiScale)
}

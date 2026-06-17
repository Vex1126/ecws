pragma ComponentBehavior: Bound

import QtQuick
import qtbase

/** Circuit editor chrome — aligned with EcHomeContent / Theme tokens. */
QtObject {
    id: root

    property bool darkTheme: false

    /** Layout scale for canvas nodes and dialog size (fonts stay fixed px like EcHome). */
    readonly property real uiScale: Math.min(1.5, Math.max(1.0, Screen.devicePixelRatio))

    readonly property color windowBg: darkTheme ? "#2a2a2e" : Theme.inesaPanelSurface || "#FFFFFF"
    readonly property color panelBg: darkTheme ? "#333338" : Theme.inesaHomeContentBg || "#E5E9ED"
    readonly property color canvasBg: darkTheme ? "#1e1e22" : Theme.inesaPanelSurface || "#FFFFFF"
    readonly property color border: darkTheme ? "#1a1a1a" : Theme.borderColor || "#E0E0E0"
    readonly property color text: darkTheme ? "#f0f0f0" : Theme.textPrimary || "#333333"
    readonly property color textDim: darkTheme ? "#b8b8b8" : Theme.textSecondary || "#666666"
    readonly property color textMuted: darkTheme ? "#9ca3af" : Theme.textDisabled || "#999999"
    readonly property color accent: Theme.inesaPrimaryBlue || "#206DB1"
    readonly property color ok: darkTheme ? "#4ade80" : Theme.successColor || "#2ecc71"
    readonly property color warn: darkTheme ? "#fbbf24" : Theme.warningColor || "#f39c12"
    readonly property color error: darkTheme ? "#f87171" : Theme.errorColor || "#e74c3c"
    readonly property int radius: Theme.radiusSmall || 4
    readonly property int radiusMedium: Theme.radiusMedium || 8

    /** EcHomeTitleSection / panel titles */
    readonly property int fontTitle: 18
    readonly property int fontSection: 16
    /** EcHome subtitles, sidebar nav, button labels */
    readonly property int fontSubtitle: 14
    /** EcHome body / table cells */
    readonly property int fontBody: Theme.fontSizeSmall || 12
    readonly property int fontSmall: Theme.fontSizeSmall || 12
    readonly property int fontTiny: Theme.fontSizeCaption || 10

    readonly property int buttonFontSize: 14
    readonly property int buttonHeight: 36
    readonly property int buttonHeightCompact: 28
    readonly property int actionButtonHeight: buttonHeight
    readonly property int buttonRadius: radiusMedium
    readonly property int rowHeight: buttonHeightCompact

    readonly property color buttonPrimary: Theme.inesaPrimaryBlue || "#206DB1"
    readonly property color buttonPrimaryHover: darkTheme ? "#2B6FAE" : "#1E40AF"
    readonly property color buttonPrimaryPressed: darkTheme ? "#1B5E93" : "#1D4ED8"
    readonly property color buttonOutlineBg: darkTheme ? "#3a3a40" : "#FFFFFF"
    readonly property color buttonOutlineBgHover: darkTheme ? "#45454c" : "#F8FAFC"
    readonly property color buttonOutlineBgPressed: darkTheme ? "#505058" : "#EEF2F7"
    readonly property color buttonOutlineBorder: darkTheme ? "#5a5a62" : border

    /** Element palette — fixed compact size */
    readonly property int paletteFontSize: fontTiny
    readonly property int paletteRowHeight: 22
}

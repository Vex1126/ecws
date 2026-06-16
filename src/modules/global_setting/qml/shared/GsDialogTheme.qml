pragma Singleton
import QtQuick
import qtbase

QtObject {
    readonly property color fgColor: "#1D2129"
    readonly property color mutedColor: "#86909C"
    readonly property color borderColor: "#E8E8E8"
    readonly property color sectionBg: "#33F5F5F5"
    readonly property color primaryColor: Theme.inesaPrimaryBlue
    readonly property color primaryTint: "#1A206DB1"
    readonly property color primaryHover: "#1A5A93"
    readonly property color mutedBg: "#F5F5F5"
    readonly property color accentColor: "#36CFC9"
    readonly property color accentTint: "#1A36CFC9"
    readonly property color accentBorder: "#4D36CFC9"
    readonly property color dialogBg: "#FFFFFF"
    readonly property color overlayDim: "#59000000"
    readonly property color warningColor: "#FF7D00"
    readonly property color successColor: "#52C41A"
    readonly property color successTint: "#1A52C41A"
    readonly property color successBg: "#3352C41A"
    readonly property color successBorder: "#4D52C41A"
    readonly property color offlineTint: "#1A86909C"
    readonly property color offlineBg: "#3386909C"
    readonly property color offlineBorder: "#4D86909C"
    readonly property color backHoverBg: "#F0F0F0"
    readonly property color backBg: "#FAFAFA"
    readonly property real iconStrokeWidth: 1.75
    readonly property int dialogRadius: 8
}

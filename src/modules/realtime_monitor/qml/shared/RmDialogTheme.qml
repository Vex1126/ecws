pragma Singleton
import QtQuick
import qtbase

QtObject {
    readonly property color fgColor: "#1D2129"
    readonly property color mutedColor: "#86909C"
    readonly property color borderColor: "#E8E8E8"
    readonly property color cardBg: "#FFFFFF"
    readonly property color mutedBg: "#F5F5F5"
    readonly property color sectionBg: "#33F5F5F5"
    readonly property color primaryColor: Theme.inesaPrimaryBlue
    readonly property color primaryHover: "#1A5A93"
    readonly property color successColor: "#00B42A"
    readonly property color warningColor: "#FF7D00"
    readonly property color dangerColor: "#F53F3F"
    readonly property color seriesCurrent: "#165DFF"
    readonly property color seriesVoltage: "#36CFC9"
    readonly property color dialogBg: "#FFFFFF"
    readonly property color overlayDimHeavy: "#80000000"
    readonly property real iconStrokeWidth: 1.75
    readonly property int dialogRadius: 8
}

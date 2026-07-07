import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import ec.MethodLibrary 1.0

Column {
    id: filterPanel

    property var host

    width: parent ? parent.width : implicitWidth
    spacing: 0

    property string potentialFilter: "auto"
    property string currentFilter: "auto"
    property string signalFilter: "auto"

    readonly property var filterOptionsPe: [
        { value: "auto", label: qsTr("自动") },
        { value: "none", label: qsTr("无") },
        { value: "150k", label: "150 kHz" },
        { value: "15k", label: "15 kHz" },
        { value: "1500", label: "1500 Hz" },
        { value: "150", label: "150 Hz" },
        { value: "15", label: "15 Hz" },
        { value: "1.5", label: "1.5 Hz" }
    ]

    readonly property var filterOptionsI: [
        { value: "auto", label: qsTr("自动") },
        { value: "none", label: qsTr("无") },
        { value: "32000", label: "32 kHz" },
        { value: "3200", label: "3200 Hz" },
        { value: "320", label: "320 Hz" },
        { value: "32", label: "32 Hz" },
        { value: "3.2", label: "3.2 Hz" },
        { value: "0.32", label: "0.32 Hz" },
        { value: "0.032", label: "0.032 Hz" }
    ]

    Rectangle {
        width: parent.width
        radius: MlDialogTheme.dialogRadius
        color: MlDialogTheme.dialogBg
        border.width: 1
        border.color: MlDialogTheme.borderColor
        implicitHeight: filterBody.implicitHeight + 48

        ColumnLayout {
            id: filterBody
            anchors.fill: parent
            anchors.margins: 24
            spacing: 20

            Row {
                spacing: 8
                SVG {
                    width: 20
                    height: 20
                    iconName: "filter"
                    iconColor: MlDialogTheme.primaryColor
                    strokeWidth: MlDialogTheme.iconStrokeWidth
                }
                Label {
                    text: qsTr("滤波器设置")
                    font.pixelSize: 16
                    font.weight: Font.Medium
                    color: MlDialogTheme.fgColor
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 12

                MlEditorFilterRow {
                    label: qsTr("电位滤波")
                    subLabel: "Potential Filter"
                    options: filterPanel.filterOptionsPe
                    value: filterPanel.potentialFilter
                    autoFreq: "15 Hz"
                    readOnly: host ? host.readOnly : false
                    onValueChanged: filterPanel.potentialFilter = value
                }

                MlEditorFilterRow {
                    label: qsTr("电流滤波")
                    subLabel: "i/E Conv Filter"
                    options: filterPanel.filterOptionsI
                    value: filterPanel.currentFilter
                    autoFreq: "3.2 Hz"
                    readOnly: host ? host.readOnly : false
                    onValueChanged: filterPanel.currentFilter = value
                }

                MlEditorFilterRow {
                    label: qsTr("信号滤波")
                    subLabel: "Signal Filter"
                    options: filterPanel.filterOptionsPe
                    value: filterPanel.signalFilter
                    autoFreq: "15 Hz"
                    readOnly: host ? host.readOnly : false
                    onValueChanged: filterPanel.signalFilter = value
                }
            }

            Rectangle {
                Layout.fillWidth: true
                radius: MlDialogTheme.dialogRadius
                color: MlDialogTheme.accentTint
                border.width: 1
                border.color: MlDialogTheme.accentBorder
                implicitHeight: filterHelpCol.implicitHeight + 32

                Column {
                    id: filterHelpCol
                    anchors.fill: parent
                    anchors.margins: 16
                    spacing: 8
                    width: parent.width

                    Label {
                        width: parent.width
                        wrapMode: Text.WordWrap
                        font.pixelSize: 12
                        text: "<font color='" + MlDialogTheme.accentColor + "'><b>"
                              + qsTr("自动模式（软件默认推荐）：")
                              + "</b></font><font color='" + MlDialogTheme.mutedColor + "'>"
                              + qsTr("仪器根据当前实验参数（扫速、采样间隔、运行时长）自动匹配最优截止频率。")
                              + "</font>"
                        textFormat: Text.RichText
                    }

                    Label {
                        width: parent.width
                        wrapMode: Text.WordWrap
                        font.pixelSize: 12
                        text: "<font color='" + MlDialogTheme.accentColor + "'><b>"
                              + qsTr("自定义档位：")
                              + "</b></font><font color='" + MlDialogTheme.mutedColor + "'>"
                              + qsTr("手动锁定固定 Hz 值，将强制设备使用该滤波频率。")
                              + "</font>"
                        textFormat: Text.RichText
                    }
                }
            }
        }
    }
}

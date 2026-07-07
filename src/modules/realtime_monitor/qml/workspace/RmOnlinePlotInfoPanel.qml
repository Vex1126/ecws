import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import ec.RealtimeMonitor 1.0

ScrollView {
    id: root
    clip: true
    ScrollBar.horizontal.policy: ScrollBar.AlwaysOff

    property var cvParams: ({})
    property var latestPoint: null
    property var peaks: ({ pa: null, pc: null })
    property bool compensated: true

    implicitWidth: 224

    ColumnLayout {
        width: 224
        spacing: 0

        RmPlotInfoSection {
            title: qsTr("技术参数")
            iconName: "slidersH"
            RmPlotInfoRow { label: qsTr("扫描速率"); value: cvParams.scanRate + " mV/s" }
            RmPlotInfoRow { label: qsTr("起始电位"); value: cvParams.ei.toFixed(2) + " V" }
            RmPlotInfoRow {
                label: qsTr("上/下顶点")
                value: cvParams.ev1.toFixed(2) + " / " + cvParams.ev2.toFixed(2) + " V"
            }
            RmPlotInfoRow { label: qsTr("段数 (Seg)"); value: String(cvParams.segments) }
            RmPlotInfoRow {
                label: qsTr("采样间隔")
                value: cvParams.sampleInterval.toFixed(2) + " s"
            }
        }

        RmPlotInfoSection {
            title: qsTr("瞬时实时值")
            iconName: "activity"
            RmPlotInfoRow {
                label: qsTr("实时电位 E")
                value: latestPoint ? Number(latestPoint.voltage).toFixed(3) + " V" : "—"
                accent: true
            }
            RmPlotInfoRow {
                label: qsTr("实时电流 I")
                value: latestPoint ? Number(latestPoint.current).toFixed(2) + " μA" : "—"
                accent: true
            }
            RmPlotInfoRow { label: qsTr("当前圈数"); value: "1 / 2" }
            RmPlotInfoRow {
                label: qsTr("已运行时长")
                value: latestPoint ? Number(latestPoint.t).toFixed(1) + " s" : "0 s"
            }
        }

        RmPlotInfoSection {
            title: qsTr("实时峰值追踪")
            iconName: "lineChart"

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0

                Label {
                    Layout.fillWidth: true
                    Layout.leftMargin: 12
                    Layout.topMargin: 4
                    text: qsTr("氧化峰（阳极）")
                    font.pixelSize: 10
                    color: RmDialogTheme.successColor
                }
                RmPlotInfoRow {
                    label: "Epa"
                    value: peaks.pa ? Number(peaks.pa.voltage).toFixed(3) + " V" : "—"
                    dense: true
                }
                RmPlotInfoRow {
                    label: "Ipa"
                    value: peaks.pa ? Number(peaks.pa.current).toFixed(2) + " μA" : "—"
                    dense: true
                }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 1
                    Layout.topMargin: 4
                    color: RmDialogTheme.borderColor
                }

                Label {
                    Layout.fillWidth: true
                    Layout.leftMargin: 12
                    Layout.topMargin: 4
                    text: qsTr("还原峰（阴极）")
                    font.pixelSize: 10
                    color: RmDialogTheme.dangerColor
                }
                RmPlotInfoRow {
                    label: "Epc"
                    value: peaks.pc ? Number(peaks.pc.voltage).toFixed(3) + " V" : "—"
                    dense: true
                }
                RmPlotInfoRow {
                    label: "Ipc"
                    value: peaks.pc ? Number(peaks.pc.current).toFixed(2) + " μA" : "—"
                    dense: true
                }

                Rectangle {
                    visible: peaks.pa && peaks.pc
                    Layout.fillWidth: true
                    Layout.preferredHeight: 1
                    Layout.topMargin: 4
                    color: RmDialogTheme.borderColor
                }
                RmPlotInfoRow {
                    visible: peaks.pa && peaks.pc
                    label: qsTr("峰间距 ΔEp")
                    value: peaks.pa && peaks.pc
                           ? Math.abs(Number(peaks.pa.voltage) - Number(peaks.pc.voltage)).toFixed(3) + " V"
                           : "—"
                    dense: true
                }
            }
        }

        RmPlotInfoSection {
            title: qsTr("硬件补偿状态")
            iconName: "zap"
            RmPlotInfoRow {
                label: qsTr("iR 补偿电阻")
                value: cvParams.iRResistance.toFixed(1) + " Ω"
            }
            RmPlotInfoRow { label: qsTr("补偿比例"); value: cvParams.iRPercent + " %" }
            RmPlotInfoRow {
                label: qsTr("正反馈补偿")
                value: root.compensated ? qsTr("已开启") : qsTr("未生效")
            }
        }
    }
}

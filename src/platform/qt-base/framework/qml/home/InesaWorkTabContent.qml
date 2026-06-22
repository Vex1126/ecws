import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import QmlBenchtop 1.0

/**
 * 由主页新建的工作区子页：仪器调优 / 定性分析 等，后续可替换为内嵌模块。
 */
Item {
    id: root
    /// tune | qualitative
    property string workKind: "tune"

    Rectangle { anchors.fill: parent; color: Theme.inesaHomeContentBg }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Theme.spacingL
        spacing: Theme.spacingL

        Label {
            text: workKind === "tune" ? qsTr("调谐校准") : qsTr("定性分析 (Qualitative)")
            font.pixelSize: Theme.fontSizeH2; font.bold: true; color: Theme.inesaPrimaryBlue; Layout.alignment: Qt.AlignLeft
        }
        Text {
            text: workKind === "tune"
                  ? qsTr("在此工作区中执行仪器调谐与相关校准。后续可在此区域嵌入调谐/校准功能模块界面。")
                  : qsTr("在此工作区中进行质谱定性数据处理。后续可在此区域嵌入定性分析模块界面。")
            font.pixelSize: Theme.fontSizeBody; color: Theme.textSecondary; wrapMode: Text.Wrap; Layout.fillWidth: true
        }
    }
}

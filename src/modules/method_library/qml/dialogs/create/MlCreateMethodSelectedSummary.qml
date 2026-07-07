import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import ec.MethodLibrary 1.0

Rectangle {
    id: root

    property var selectedBaseMethod: null

    visible: selectedBaseMethod !== null
    Layout.fillWidth: true
    Layout.preferredHeight: visible ? selectedBox.implicitHeight + 24 : 0
    radius: MlDialogTheme.dialogRadius
    color: MlDialogTheme.infoAccentTint
    border.width: 1
    border.color: MlDialogTheme.infoAccentBorder

    ColumnLayout {
        id: selectedBox
        anchors.fill: parent
        anchors.margins: 12
        spacing: 4

        Label {
            text: qsTr("已选择基础方法")
            font.pixelSize: 12
            font.weight: Font.Medium
            color: MlDialogTheme.infoAccentColor
        }

        Label {
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            text: root.selectedBaseMethod
                  ? (String(root.selectedBaseMethod.name) + " ("
                     + String(root.selectedBaseMethod.methodCode
                              || root.selectedBaseMethod.nameEn) + ") - "
                     + qsTr("将复制其参数配置"))
                  : ""
            font.pixelSize: 13
            color: MlDialogTheme.fgColor
        }
    }
}

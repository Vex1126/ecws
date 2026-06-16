import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import Ms.MethodLibrary 1.0

ColumnLayout {
    id: root

    property var host
    property var systemMethods: []
    property var selectedBaseMethod: null

    signal templateSelected(var method)

    Layout.fillWidth: true
    spacing: 12

    Label {
        text: qsTr("2. 选择基础方法模板")
        font.pixelSize: 16
        font.weight: Font.Medium
        color: MlDialogTheme.fgColor
    }

    GridLayout {
        Layout.fillWidth: true
        columns: width >= 640 ? 2 : 1
        columnSpacing: 12
        rowSpacing: 12

        Repeater {
            model: root.systemMethods

            delegate: Rectangle {
                required property var modelData
                Layout.fillWidth: true
                radius: MlDialogTheme.dialogRadius
                color: root.selectedBaseMethod
                       && String(root.selectedBaseMethod.id) === String(modelData.id)
                       ? "#1A206DB1" : MlDialogTheme.dialogBg
                border.width: 1
                border.color: root.selectedBaseMethod
                              && String(root.selectedBaseMethod.id) === String(modelData.id)
                              ? MlDialogTheme.primaryColor
                              : (tplMouse.containsMouse ? "#80206DB1" : MlDialogTheme.borderColor)

                implicitHeight: tplRow.implicitHeight + 24

                RowLayout {
                    id: tplRow
                    anchors.fill: parent
                    anchors.margins: 12
                    spacing: 12

                    Rectangle {
                        Layout.preferredWidth: 40
                        Layout.preferredHeight: 40
                        radius: MlDialogTheme.dialogRadius
                        color: root.selectedBaseMethod
                               && String(root.selectedBaseMethod.id) === String(modelData.id)
                               ? "#33206DB1" : MlDialogTheme.mutedBg

                        SVG {
                            anchors.centerIn: parent
                            width: 20
                            height: 20
                            iconName: String(modelData.icon || "activity")
                            iconColor: root.selectedBaseMethod
                                       && String(root.selectedBaseMethod.id) === String(modelData.id)
                                       ? MlDialogTheme.primaryColor : MlDialogTheme.mutedColor
                            strokeWidth: MlDialogTheme.iconStrokeWidth
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2

                        Label {
                            text: String(modelData.name || "")
                            font.pixelSize: 14
                            font.weight: Font.Medium
                            color: MlDialogTheme.fgColor
                        }

                        Label {
                            text: (String(modelData.methodCode || modelData.nameEn || ""))
                                  + " • " + String(modelData.category || "")
                            font.pixelSize: 12
                            color: MlDialogTheme.mutedColor
                        }
                    }
                }

                MouseArea {
                    id: tplMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.templateSelected(modelData)
                }
            }
        }
    }
}

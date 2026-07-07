import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import ec.MethodLibrary 1.0

Popup {
    id: root

    property var systemMethods: []

    signal createRequested(string baseMethodId, string name, string nameEn)

    property string newMethodName: ""
    property string newMethodNameEn: ""
    property var selectedBaseMethod: null

    readonly property bool canCreate: selectedBaseMethod !== null && newMethodName.trim().length > 0

    modal: true
    focus: true
    closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside
    padding: 0
    anchors.centerIn: Overlay.overlay
    width: Math.min(Overlay.overlay ? Overlay.overlay.width * 0.9 : 960, 960)
    height: Math.min(Overlay.overlay ? Overlay.overlay.height * 0.8 : 720, 720)

    onOpened: {
        newMethodName = ""
        newMethodNameEn = ""
        selectedBaseMethod = null
    }

    background: Rectangle {
        radius: MlDialogTheme.dialogRadius
        color: MlDialogTheme.dialogBg
        border.width: 1
        border.color: MlDialogTheme.borderColor
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        MlDialogHeader {
            title: qsTr("新建自定义方法")
            subtitle: qsTr("选择系统方法作为模板，创建自定义方法")
            onCloseClicked: root.close()
        }

        MlDialogSeparator {}

        Flickable {
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            contentWidth: width
            contentHeight: scrollColumn.implicitHeight + 48
            boundsBehavior: Flickable.StopAtBounds

            ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

            ColumnLayout {
                id: scrollColumn
                width: parent.width - 48
                x: 24
                y: 24
                spacing: 24

                MlCreateMethodNameFields {
                    id: nameSection
                    host: root
                }

                MlCreateMethodTemplateGrid {
                    host: root
                    systemMethods: root.systemMethods
                    selectedBaseMethod: root.selectedBaseMethod
                    onTemplateSelected: function(method) { root.selectedBaseMethod = method }
                }

                MlCreateMethodSelectedSummary {
                    selectedBaseMethod: root.selectedBaseMethod
                }
            }
        }

        MlDialogSeparator {}

        MlDialogFooter {
            primaryText: qsTr("创建方法")
            primaryEnabled: root.canCreate
            onCancelClicked: root.close()
            onPrimaryClicked: {
                root.createRequested(String(root.selectedBaseMethod.id),
                                     root.newMethodName.trim(),
                                     root.newMethodNameEn.trim())
                root.close()
            }
        }
    }
}

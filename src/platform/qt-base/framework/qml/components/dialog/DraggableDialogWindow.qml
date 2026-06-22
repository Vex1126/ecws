import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import QmlBenchtop 1.0

Item {
    id: root
    visible: false

    default property alias content: contentPlaceholder.data

    property int dialogWidth: 400
    property int dialogHeight: 600
    property string title: ""
    property string cancelButtonText: "取消"
    property string confirmButtonText: "确定"
    property bool showCancelButton: true
    property bool showConfirmButton: true
    property bool showMask: false
    property bool lockBackground: false
    property int titleBarHeight: 59
    property int footerHeight: 70
    property int contentMargin: 10
    property int buttonSpacing: 16
    property bool closeOnConfirm: true
    property color barBackgroundColor: "#E0E0E0"
    property color barBorderColor: "#9E9E9E"
    property real dialogX: Math.round(((parent ? parent.width : root.width) - dialogWidth) / 2)
    property real dialogY: Math.round(((parent ? parent.height : root.height) - dialogHeight) / 2)

    signal confirmed()
    signal cancelled()

    anchors.fill: parent
    z: 9999

    Rectangle {
        id: mask
        anchors.fill: parent
        visible: root.showMask
        color: "#80000000"
        MouseArea {
            anchors.fill: parent
            enabled: root.lockBackground
            onClicked: { }
        }
    }

    Rectangle {
        id: dialog
        width: root.dialogWidth
        height: root.dialogHeight
        x: root.dialogX
        y: root.dialogY
        color: Theme.surfaceColor
        clip: true
        border.color: root.barBorderColor
        border.width: 1

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: dialog.border.width
            spacing: 0

            Rectangle {
                id: titleBar
                Layout.fillWidth: true
                Layout.preferredHeight: root.titleBarHeight
                color: root.barBackgroundColor

                DragHandler {
                    target: dialog
                    xAxis.minimum: 0
                    yAxis.minimum: 0
                    xAxis.maximum: Math.max(0, root.width - dialog.width)
                    yAxis.maximum: Math.max(0, root.height - dialog.height)
                    onActiveChanged: if (active) dialog.z = dialog.z + 1
                }

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 10
                    anchors.rightMargin: Theme.spacingM
                    spacing: Theme.spacingS

                    Text {
                        text: root.title
                        font.pixelSize: 16
                        font.bold: true
                        color: Theme.textPrimary
                        elide: Text.ElideRight
                        Layout.fillWidth: true
                    }

                    SVG {
                        width: 20
                        height: 20
                        iconName: "close"
                        iconColor: Theme.textSecondary
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                root.visible = false
                                root.cancelled()
                            }
                        }
                    }
                }
            }
            Rectangle { width: parent.width; height: 1; color: "#D0D0D0" }

            Item {
                id: contentPlaceholder
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.margins: root.contentMargin
            }

            Rectangle { width: parent.width; height: 1; color: "#D0D0D0" }

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: root.footerHeight
                color: root.barBackgroundColor
                radius: Theme.radiusSmall

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: Theme.spacingL
                    anchors.rightMargin: 10
                    spacing: root.buttonSpacing
                    layoutDirection: Qt.RightToLeft

                    FigmaButton {
                        visible: root.showConfirmButton
                        text: root.confirmButtonText
                        Layout.preferredHeight: Math.max(24, root.footerHeight - 8)
                        Layout.preferredWidth: 90
                        font.pixelSize: Theme.fontSizeSmall
                        palette.button: "#1565C0"
                        palette.buttonText: "white"
                        onClicked: {
                            root.confirmed()
                            if (root.closeOnConfirm) root.visible = false
                        }
                    }

                    FigmaButton {
                        visible: root.showCancelButton
                        text: root.cancelButtonText
                        Layout.preferredHeight: Math.max(24, root.footerHeight - 8)
                        Layout.preferredWidth: 90
                        font.pixelSize: Theme.fontSizeSmall
                        palette.button: root.barBackgroundColor
                        palette.buttonText: Theme.textPrimary
                        onClicked: {
                            root.visible = false
                            root.cancelled()
                        }
                    }

                    Item { Layout.fillWidth: true }
                }
            }
        }
    }
}

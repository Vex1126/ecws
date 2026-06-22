import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import QmlBenchtop 1.0

Popup {
    id: root

    default property alias content: contentPlaceholder.data

    property int dialogWidth: 400
    property int dialogHeight: 600
    width: dialogWidth
    height: dialogHeight

    property string title: ""
    property string cancelButtonText: "取消"
    property string confirmButtonText: "确定"
    property bool showCancelButton: true
    property bool showConfirmButton: true
    property bool closeOnConfirm: true
    property bool showHeaderCloseButton: true

    modal: true
    focus: true
    closePolicy: Popup.CloseOnEscape
    padding: 0

    x: parent ? Math.round((parent.width - width) / 2) : 0
    y: parent ? Math.round((parent.height - height) / 2) : 0

    signal confirmed()
    signal cancelled()

    background: Rectangle {
        color: Theme.surfaceColor
        border.width: 0
        radius: Theme.radiusSmall
    }

    contentItem: Item {
        implicitWidth: root.dialogWidth
        implicitHeight: root.dialogHeight

        ColumnLayout {
            anchors.fill: parent
            spacing: 0

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 59
                color: "#E0E0E0"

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
                    }
                    Item { Layout.fillWidth: true }
                    SVG {
                        visible: root.showHeaderCloseButton
                        width: 20
                        height: 20
                        iconName: "close"
                        iconColor: Theme.textSecondary
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                root.close()
                                root.cancelled()
                            }
                        }
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 1
                color: "#9E9E9E"
            }

            Item {
                id: contentPlaceholder
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.margins: 10
                clip: true
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 1
                color: "#9E9E9E"
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 70
                color: "#E0E0E0"

                RowLayout {
                    anchors.fill: parent
                    anchors.rightMargin: Theme.spacingL
                    anchors.leftMargin: Theme.spacingL
                    spacing: 16
                    layoutDirection: Qt.RightToLeft

                    FigmaButton {
                        visible: root.showConfirmButton
                        text: root.confirmButtonText
                        Layout.preferredHeight: 32
                        Layout.preferredWidth: 90
                        font.pixelSize: Theme.fontSizeSmall
                        palette.button: "#1565C0"
                        palette.buttonText: "white"
                        onClicked: {
                            root.confirmed()
                            if (root.closeOnConfirm) root.close()
                        }
                    }
                    FigmaButton {
                        visible: root.showCancelButton
                        text: root.cancelButtonText
                        Layout.preferredHeight: 32
                        Layout.preferredWidth: 90
                        font.pixelSize: Theme.fontSizeSmall
                        palette.button: "#E0E0E0"
                        palette.buttonText: Theme.textPrimary
                        onClicked: {
                            root.close()
                            root.cancelled()
                        }
                    }
                    Item { Layout.fillWidth: true }
                }
            }
        }
    }
}

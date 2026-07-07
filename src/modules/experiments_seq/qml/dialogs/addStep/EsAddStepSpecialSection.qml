import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import ec.ExperimentsSeq 1.0

ColumnLayout {
    id: root

    property string title: ""
    property string iconName: "activity"
    property color themeColor: "#722ED1"
    property string badgeText: ""
    property var methods: []
    property int gridColumns: root.width >= 768 ? 2 : 1
    signal methodTriggered(var method)

    readonly property color fgColor: EsDialogTheme.fgColor
    readonly property color mutedColor: EsDialogTheme.mutedColor
    readonly property color borderColor: EsDialogTheme.borderColor
    readonly property real iconStrokeWidth: EsDialogTheme.iconStrokeWidth

    spacing: 12

    RowLayout {
        Layout.fillWidth: true
        spacing: 8
        SVG { width: 20; height: 20; iconName: root.iconName; iconColor: root.themeColor; strokeWidth: root.iconStrokeWidth }
        Label {
            text: root.title
            font.pixelSize: 16
            font.weight: Font.Medium
            color: root.fgColor
            Layout.fillWidth: true
        }
    }

    Flow {
        id: methodFlow
        Layout.fillWidth: true
        spacing: 12

        readonly property real cellWidth: root.width > 0 && root.gridColumns > 0
            ? (width - spacing * (root.gridColumns - 1)) / root.gridColumns
            : 0

        Repeater {
            model: root.methods

            delegate: Rectangle {
                width: methodFlow.cellWidth > 0 ? methodFlow.cellWidth : parent.width
                height: 64
                radius: 8
                border.width: 1
                property var meth: modelData
                border.color: cardMouse.containsMouse ? root.themeColor : Qt.rgba(root.themeColor.r, root.themeColor.g, root.themeColor.b, 0.4)
                color: cardMouse.containsMouse ? Qt.rgba(root.themeColor.r, root.themeColor.g, root.themeColor.b, 0.05) : "#FFFFFF"

                RowLayout {
                    anchors.fill: parent
                    anchors.margins: 12
                    spacing: 12

                    Rectangle {
                        Layout.preferredWidth: 40
                        Layout.preferredHeight: 40
                        radius: 8
                        color: Qt.rgba(root.themeColor.r, root.themeColor.g, root.themeColor.b, 0.1)

                        SVG {
                            anchors.centerIn: parent
                            width: 20
                            height: 20
                            iconName: root.iconName
                            iconColor: root.themeColor
                            strokeWidth: root.iconStrokeWidth
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2

                        Row {
                            id: titleRow
                            spacing: 8
                            width: parent.width

                            Label {
                                text: String(meth.name || "")
                                font.pixelSize: 14
                                font.weight: Font.Medium
                                color: root.fgColor
                                elide: Text.ElideRight
                                maximumLineCount: 1
                                width: {
                                    var available = titleRow.width - badgeBox.width - titleRow.spacing
                                    if (available <= 0)
                                        return implicitWidth
                                    return Math.min(implicitWidth, available)
                                }
                            }

                            Rectangle {
                                id: badgeBox
                                radius: 4
                                color: Qt.rgba(root.themeColor.r, root.themeColor.g, root.themeColor.b, 0.1)
                                border.width: 1
                                border.color: Qt.rgba(root.themeColor.r, root.themeColor.g, root.themeColor.b, 0.3)
                                height: 18
                                width: badgeLabel.implicitWidth + 12

                                Label {
                                    id: badgeLabel
                                    anchors.centerIn: parent
                                    text: root.badgeText
                                    font.pixelSize: 10
                                    color: root.themeColor
                                }
                            }
                        }

                        Label {
                            text: String(meth.nameEn || "") + " • " + String(meth.description || "")
                            font.pixelSize: 12
                            color: root.mutedColor
                            elide: Text.ElideRight
                            Layout.fillWidth: true
                        }
                    }
                }

                MouseArea {
                    id: cardMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.methodTriggered(meth)
                }
            }
        }
    }
}

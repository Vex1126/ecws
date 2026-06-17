import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import Ms.ExperimentsSeq 1.0

ColumnLayout {
    property var host

    Layout.fillWidth: true
    Layout.leftMargin: 24
    Layout.rightMargin: 24
    Layout.topMargin: 24
    spacing: 12

    RowLayout {
        spacing: 8
        SVG { width: 20; height: 20; iconName: "zap"; iconColor: host.primaryColor; strokeWidth: host.iconStrokeWidth }
        Label {
            text: qsTr("序列模块")
            font.pixelSize: 16
            font.weight: Font.Medium
            color: host.fgColor
        }
    }

    RowLayout {
        id: modRow
        Layout.fillWidth: true
        spacing: 12

        Repeater {
            model: ExperimentSequenceStore.sequenceModules()

            delegate: Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: host.moduleCardHeight
                Layout.maximumHeight: host.moduleCardHeight
                radius: 8
                border.width: 1
                property var mod: modelData
                property color modClr: host.moduleColor(String(mod.color || "primary"))
                border.color: modMouse.containsMouse
                    ? host.moduleHoverBorder(String(mod.color || "primary"))
                    : host.borderColor
                color: modMouse.containsMouse
                    ? host.moduleHoverBg(String(mod.color || "primary"))
                    : "#FFFFFF"

                Column {
                    id: modCol
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: host.moduleCardPadding
                    spacing: 0

                    Rectangle {
                        width: 48
                        height: 48
                        radius: 8
                        color: modMouse.containsMouse
                            ? Qt.rgba(modClr.r, modClr.g, modClr.b, 0.2)
                            : host.moduleIconBg(String(mod.color || "primary"))

                        SVG {
                            anchors.centerIn: parent
                            width: 24
                            height: 24
                            iconName: String(mod.icon || "zap")
                            iconColor: modClr
                            strokeWidth: host.iconStrokeWidth
                        }
                    }

                    Item { width: 1; height: host.moduleIconGap }

                    Label {
                        width: parent.width
                        height: host.moduleTitleHeight
                        text: String(mod.name || "")
                        font.pixelSize: 14
                        font.weight: Font.Medium
                        lineHeight: 1.2
                        lineHeightMode: Text.ProportionalHeight
                        color: host.fgColor
                        wrapMode: Text.WordWrap
                        maximumLineCount: 2
                        elide: Text.ElideRight
                        horizontalAlignment: Text.AlignLeft
                        verticalAlignment: Text.AlignTop
                    }

                    Item { width: 1; height: host.moduleTitleDescGap }

                    Label {
                        width: parent.width
                        height: host.moduleDescHeight
                        text: String(mod.description || "")
                        font.pixelSize: 12
                        lineHeight: 16
                        lineHeightMode: Text.FixedHeight
                        color: host.mutedColor
                        wrapMode: Text.WordWrap
                        maximumLineCount: 2
                        elide: Text.ElideRight
                        horizontalAlignment: Text.AlignLeft
                        verticalAlignment: Text.AlignTop
                    }
                }

                MouseArea {
                    id: modMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        host.moduleSelected(String(mod.id), String(mod.name))
                        host.close()
                    }
                }
            }
        }
    }
}

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import ec.ExperimentsSeq 1.0

ColumnLayout {
    id: root

    property var host
    property var copySequences: []
    property string copySourceId: ""

    signal sourceSelected(string sourceId)

    Layout.fillWidth: true
    spacing: 0

    Label {
        Layout.bottomMargin: 8
        text: qsTr("选择复制来源")
        font.pixelSize: 14
        color: host ? host.fgColor : EsDialogTheme.fgColor
    }

    ScrollView {
        id: copyScroll
        Layout.fillWidth: true
        Layout.preferredHeight: Math.min(192, copyListCol.implicitHeight)
        clip: true
        ScrollBar.horizontal.policy: ScrollBar.AlwaysOff

        ColumnLayout {
            id: copyListCol
            width: copyScroll.availableWidth > 0 ? copyScroll.availableWidth : copyScroll.width
            spacing: 6

            Repeater {
                model: root.copySequences

                delegate: Rectangle {
                    required property var modelData
                    required property int index

                    Layout.fillWidth: true
                    Layout.preferredHeight: 44
                    radius: EsDialogTheme.dialogRadius
                    border.width: 1
                    border.color: root.copySourceId === modelData.id
                        ? (host ? host.primaryColor : EsDialogTheme.primaryColor)
                        : (sourceMouse.containsMouse ? "#4D206DB1" : (host ? host.borderColor : EsDialogTheme.borderColor))
                    color: root.copySourceId === modelData.id
                        ? (host ? host.primaryTint : EsDialogTheme.primaryTint)
                        : EsDialogTheme.dialogBg

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 16
                        anchors.rightMargin: 16
                        spacing: 8

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8

                            Label {
                                text: modelData.name
                                font.pixelSize: 14
                                color: host ? host.fgColor : EsDialogTheme.fgColor
                                elide: Text.ElideRight
                                Layout.fillWidth: true
                            }

                            Label {
                                text: qsTr("%1 步骤").arg(modelData.stepCount || 0)
                                font.pixelSize: 12
                                color: host ? host.mutedColor : EsDialogTheme.mutedColor
                            }
                        }

                        Rectangle {
                            Layout.preferredHeight: 20
                            Layout.preferredWidth: channelBadge.implicitWidth + 16
                            radius: 4
                            color: host ? host.mutedBg : EsDialogTheme.mutedBg

                            Label {
                                id: channelBadge
                                anchors.centerIn: parent
                                text: qsTr("通道 %1").arg(Number(modelData.channelId) + 1)
                                font.pixelSize: 11
                                color: host ? host.mutedColor : EsDialogTheme.mutedColor
                            }
                        }
                    }

                    MouseArea {
                        id: sourceMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.sourceSelected(modelData.id)
                    }
                }
            }
        }
    }
}

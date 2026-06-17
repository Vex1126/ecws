import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase

Rectangle {
    id: root

    property var theme: null
    property var rows: []

    signal pointMaskToggled(int rowIndex, bool hidden)

    /** DearEIS format_number(significants=4) — display only. */
    function formatNumber(value) {
        var n = Number(value)
        if (!isFinite(n))
            return ""
        if (n === 0)
            return "0"
        var exp = Math.floor(Math.log10(Math.abs(n)))
        var scale = Math.pow(10, 3 - exp)
        return (Math.round(n * scale) / scale).toString()
    }

    color: "#FFFFFF"
    border.color: "#DCE3EB"
    border.width: 1

    readonly property var columns: [
        { key: "hidden", title: qsTr("Mask"), width: 48 },
        { key: "index", title: qsTr("索引"), width: 52 },
        { key: "freq", title: qsTr("f (Hz)"), width: 88 },
        { key: "re", title: qsTr("Re(Z) (Ω)"), width: 96 },
        { key: "negIm", title: qsTr("-Im(Z) (Ω)"), width: 96 },
        { key: "mod", title: qsTr("Mod(Z) (Ω)"), width: 96 },
        { key: "negPhase", title: qsTr("-Phase(Z) (°)"), width: 110 }
    ]
    readonly property int tableWidth: 48 + 52 + 88 + 96 + 96 + 96 + 110

    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: 34
            Layout.minimumHeight: 34
            Layout.maximumHeight: 34
            spacing: 0
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 34
                Layout.minimumHeight: 34
                Layout.maximumHeight: 34
                color: "#EEF2F6"
                border.color: "#D5DEE8"
                border.width: 1

                Row {
                    anchors.fill: parent
                    spacing: 0

                    Repeater {
                        model: root.columns
                        delegate: Rectangle {
                            required property var modelData
                            required property int index
                            width: modelData.width
                            height: parent.height
                            color: "transparent"
                            border.width: 0

                            Label {
                                anchors.centerIn: parent
                                text: modelData.title
                                color: Theme.textSecondary
                                font.pixelSize: 12
                                font.weight: Font.Medium
                            }

                            Rectangle {
                                anchors.right: parent.right
                                anchors.top: parent.top
                                anchors.bottom: parent.bottom
                                width: 1
                                color: "#D5DEE8"
                                visible: index < root.columns.length - 1
                            }
                        }
                    }
                }
            }
        }

        Flickable {
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            contentWidth: Math.max(width, root.tableWidth)
            contentHeight: tableColumn.height
            boundsBehavior: Flickable.StopAtBounds

            Column {
                id: tableColumn
                width: Math.max(parent.width, root.tableWidth)

                Repeater {
                    model: root.rows

                    delegate: Rectangle {
                        required property var modelData
                        required property int index
                        width: tableColumn.width
                        height: 30
                        color: index % 2 === 0 ? "#FFFFFF" : "#F8FAFD"
                        border.width: 1
                        border.color: "#EEF2F6"

                        Row {
                            anchors.fill: parent
                            spacing: 0

                            Item {
                                width: 48
                                height: parent.height
                                CheckBox {
                                    id: rowMaskCheck
                                    anchors.centerIn: parent
                                    checked: modelData.hidden
                                    onToggled: root.pointMaskToggled(index, checked)
                                    indicator: Rectangle {
                                        width: 16
                                        height: 16
                                        radius: 4
                                        border.width: 1
                                        border.color: parent.checked ? "#5093F4" : "#C7D2DE"
                                        color: parent.checked ? "#5093F4" : "#FFFFFF"
                                        Text {
                                            anchors.centerIn: parent
                                            text: "\u2713"
                                            color: "#FFFFFF"
                                            font.pixelSize: 11
                                            visible: rowMaskCheck.checked
                                        }
                                    }
                                }
                            }
                            Label {
                                width: 52
                                height: parent.height
                                text: String(modelData.index)
                                color: Theme.textPrimary
                                font.pixelSize: 11
                                horizontalAlignment: Text.AlignHCenter
                                verticalAlignment: Text.AlignVCenter
                            }
                            Label {
                                width: 88
                                height: parent.height
                                text: root.formatNumber(modelData.freq)
                                color: Theme.textPrimary
                                font.pixelSize: 11
                                horizontalAlignment: Text.AlignRight
                                verticalAlignment: Text.AlignVCenter
                                rightPadding: 6
                            }
                            Label {
                                width: 96
                                height: parent.height
                                text: root.formatNumber(modelData.re)
                                color: Theme.textPrimary
                                font.pixelSize: 11
                                horizontalAlignment: Text.AlignRight
                                verticalAlignment: Text.AlignVCenter
                                rightPadding: 6
                            }
                            Label {
                                width: 96
                                height: parent.height
                                text: root.formatNumber(modelData.negIm)
                                color: Theme.textPrimary
                                font.pixelSize: 11
                                horizontalAlignment: Text.AlignRight
                                verticalAlignment: Text.AlignVCenter
                                rightPadding: 6
                            }
                            Label {
                                width: 96
                                height: parent.height
                                text: root.formatNumber(modelData.mod)
                                color: Theme.textPrimary
                                font.pixelSize: 11
                                horizontalAlignment: Text.AlignRight
                                verticalAlignment: Text.AlignVCenter
                                rightPadding: 6
                            }
                            Label {
                                width: 110
                                height: parent.height
                                text: root.formatNumber(modelData.negPhase)
                                color: Theme.textPrimary
                                font.pixelSize: 11
                                horizontalAlignment: Text.AlignRight
                                verticalAlignment: Text.AlignVCenter
                                rightPadding: 6
                            }
                        }
                    }
                }
            }

            ScrollBar.vertical: ScrollBar {
                policy: ScrollBar.AsNeeded
            }
        }
    }
}

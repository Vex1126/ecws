import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import Ms.ExperimentsSeq 1.0
import Ms.MethodLibrary 1.0

Popup {
    id: root
    signal methodSelected(string methodId, string name)
    signal moduleSelected(string moduleId, string name)

    property string searchQuery: ""
    property var methodResults: MethodLibraryStore.filteredMethods(searchQuery, "all", "all")

    onSearchQueryChanged: methodResults = MethodLibraryStore.filteredMethods(searchQuery, "all", "all")

    modal: true
    focus: true
    closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside
    padding: 0
    width: Math.min(960, (parent ? parent.width : 960) - 40)
    height: Math.min(640, (parent ? parent.height : 640) - 40)
    x: parent ? Math.round((parent.width - width) / 2) : 0
    y: parent ? Math.round((parent.height - height) / 2) : 0

    function moduleColor(colorKey) {
        switch (colorKey) {
        case "accent": return "#36CFC9"
        case "warning": return "#FF7D00"
        case "secondary": return "#6B7C8F"
        case "success": return "#52C41A"
        default: return Theme.inesaPrimaryBlue
        }
    }

    Overlay.modal: Rectangle { color: "#59000000" }
    background: Rectangle { radius: 8; color: "#FFFFFF"; border.width: 1; border.color: "#E8E8E8" }

    contentItem: ColumnLayout {
        spacing: 0
        RowLayout {
            Layout.fillWidth: true
            Layout.margins: 24
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 4
                Label { text: qsTr("添加步骤"); font.pixelSize: 18; font.weight: Font.Medium; color: "#1D2129" }
                Label { text: qsTr("从方法库选择实验方法或序列模块"); font.pixelSize: 14; color: "#86909C" }
            }
            Rectangle {
                Layout.preferredWidth: 32
                Layout.preferredHeight: 32
                radius: 8
                color: closeMouse.containsMouse ? "#F5F5F5" : "transparent"
                SVG { anchors.centerIn: parent; width: 20; height: 20; iconName: "close"; iconColor: "#86909C" }
                MouseArea { id: closeMouse; anchors.fill: parent; hoverEnabled: true; onClicked: root.close() }
            }
        }
        Rectangle { Layout.fillWidth: true; height: 1; color: "#E8E8E8" }

        Flickable {
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            contentWidth: width
            contentHeight: bodyCol.implicitHeight
            ColumnLayout {
                id: bodyCol
                width: parent.width
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.margins: 24
                spacing: 24

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 12
                    RowLayout {
                        spacing: 8
                        SVG { width: 20; height: 20; iconName: "zap"; iconColor: Theme.inesaPrimaryBlue }
                        Label { text: qsTr("序列模块"); font.pixelSize: 16; font.weight: Font.Medium; color: "#1D2129" }
                    }
                    GridLayout {
                        Layout.fillWidth: true
                        columns: width < 640 ? 2 : 4
                        columnSpacing: 12
                        rowSpacing: 12
                        Repeater {
                            model: ExperimentSequenceStore.sequenceModules()
                            delegate: Rectangle {
                                Layout.fillWidth: true
                                Layout.preferredHeight: modCol.implicitHeight + 32
                                radius: 8
                                border.width: 1
                                border.color: modMouse.containsMouse ? root.moduleColor(modelData.color) : "#E8E8E8"
                                color: modMouse.containsMouse ? "#0D206DB1" : "#FFFFFF"
                                property var mod: modelData
                                ColumnLayout {
                                    id: modCol
                                    anchors.fill: parent
                                    anchors.margins: 16
                                    spacing: 8
                                    Rectangle {
                                        Layout.preferredWidth: 48
                                        Layout.preferredHeight: 48
                                        radius: 8
                                        color: {
                                            switch (mod.color) {
                                            case "accent": return "#1A36CFC9"
                                            case "warning": return "#1AFF7D00"
                                            case "secondary": return "#1A6B7C8F"
                                            case "success": return "#1A52C41A"
                                            default: return "#1A206DB1"
                                            }
                                        }
                                        SVG {
                                            anchors.centerIn: parent
                                            width: 24
                                            height: 24
                                            iconName: String(mod.icon || "zap")
                                            iconColor: root.moduleColor(mod.color)
                                        }
                                    }
                                    Label { text: String(mod.name || ""); font.pixelSize: 14; font.weight: Font.Medium; color: "#1D2129" }
                                    Label { text: String(mod.description || ""); font.pixelSize: 12; color: "#86909C"; wrapMode: Text.WordWrap; Layout.fillWidth: true }
                                }
                                MouseArea {
                                    id: modMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    onClicked: {
                                        root.moduleSelected(String(mod.id), String(mod.name))
                                        root.close()
                                    }
                                }
                            }
                        }
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 12
                    RowLayout {
                        Layout.fillWidth: true
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8
                            SVG { width: 20; height: 20; iconName: "flaskConical"; iconColor: Theme.inesaPrimaryBlue }
                            Label { text: qsTr("实验方法库"); font.pixelSize: 16; font.weight: Font.Medium; color: "#1D2129" }
                        }
                        Rectangle {
                            Layout.preferredWidth: 256
                            Layout.preferredHeight: 36
                            radius: 8
                            border.width: 1
                            border.color: "#E8E8E8"
                            color: "#FFFFFF"
                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 12
                                anchors.rightMargin: 12
                                SVG { width: 16; height: 16; iconName: "search"; iconColor: "#86909C" }
                                TextField {
                                    Layout.fillWidth: true
                                    placeholderText: qsTr("搜索方法...")
                                    font.pixelSize: 13
                                    text: root.searchQuery
                                    onTextChanged: root.searchQuery = text
                                    background: Item {}
                                }
                            }
                        }
                    }
                    GridLayout {
                        Layout.fillWidth: true
                        columns: width < 640 ? 1 : 2
                        columnSpacing: 12
                        rowSpacing: 12
                        Repeater {
                            model: root.methodResults
                            delegate: Rectangle {
                                Layout.fillWidth: true
                                Layout.preferredHeight: methRow.implicitHeight + 24
                                radius: 8
                                border.width: 1
                                property bool isCustom: String(modelData.type || "") === "custom"
                                                || String(modelData.id || "").startsWith("USR-")
                                border.color: isCustom
                                    ? (methMouse.containsMouse ? "#36CFC9" : "#8036CFC9")
                                    : (methMouse.containsMouse ? Theme.inesaPrimaryBlue : "#E8E8E8")
                                color: methMouse.containsMouse ? "#0D206DB1" : "#FFFFFF"
                                property var meth: modelData
                                RowLayout {
                                    id: methRow
                                    anchors.fill: parent
                                    anchors.margins: 12
                                    spacing: 12
                                    Rectangle {
                                        Layout.preferredWidth: 40
                                        Layout.preferredHeight: 40
                                        radius: 8
                                        color: isCustom ? "#1A36CFC9" : "#1A206DB1"
                                        SVG {
                                            anchors.centerIn: parent
                                            width: 20
                                            height: 20
                                            iconName: "flaskConical"
                                            iconColor: isCustom ? "#36CFC9" : Theme.inesaPrimaryBlue
                                        }
                                    }
                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 2
                                        RowLayout {
                                            spacing: 8
                                            Label {
                                                text: String(meth.name || "")
                                                font.pixelSize: 14
                                                font.weight: Font.Medium
                                                color: "#1D2129"
                                            }
                                            Rectangle {
                                                visible: isCustom
                                                radius: 4
                                                color: "#1A36CFC9"
                                                border.width: 1
                                                border.color: "#4D36CFC9"
                                                Layout.preferredHeight: 18
                                                Layout.preferredWidth: customTag.implicitWidth + 12
                                                Label {
                                                    id: customTag
                                                    anchors.centerIn: parent
                                                    text: qsTr("自定义")
                                                    font.pixelSize: 10
                                                    color: "#36CFC9"
                                                }
                                            }
                                        }
                                        Label {
                                            text: String(meth.nameEn || meth.methodCode || "") + " • " + String(meth.category || "")
                                            font.pixelSize: 12
                                            color: "#86909C"
                                        }
                                    }
                                }
                                MouseArea {
                                    id: methMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    onClicked: {
                                        root.methodSelected(String(meth.id),
                                            String(meth.name) + " (" + String(meth.nameEn) + ")")
                                        root.close()
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }

        Rectangle { Layout.fillWidth: true; height: 1; color: "#E8E8E8" }
        RowLayout {
            Layout.fillWidth: true
            Layout.margins: 24
            Item { Layout.fillWidth: true }
            Rectangle {
                Layout.preferredWidth: 96
                Layout.preferredHeight: 36
                radius: 8
                color: cancelMouse.containsMouse ? "#F5F5F5" : "#FFFFFF"
                border.width: 1
                border.color: "#E8E8E8"
                Label { anchors.centerIn: parent; text: qsTr("取消"); font.pixelSize: 14; color: "#1D2129" }
                MouseArea { id: cancelMouse; anchors.fill: parent; hoverEnabled: true; onClicked: root.close() }
            }
        }
    }
}

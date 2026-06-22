import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15

// TabBar + StackLayout，子页数量须与 tabLabels 一致
Item {
    id: root
    implicitWidth: 360
    implicitHeight: 220
    property var tabLabels: ["一", "二", "三"]
    default property alias _pages: stack.children

    property color tabBackground: "transparent"
    property color textColor: "#ffffff"
    property color accentColor: "#206DB1"

    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        TabBar {
            id: bar
            background: Rectangle { color: root.tabBackground }

            Repeater {
                model: root.tabLabels
                TabButton {
                    id: tbtn
                    text: (index >= 0 && index < root.tabLabels.length) ? root.tabLabels[index] : ""
                    width: Math.max(72, tbtnText.implicitWidth + 20)

                    contentItem: Text {
                        id: tbtnText
                        text: tbtn.text
                        color: tbtn.down ? root.accentColor
                                         : tbtn.checked ? root.accentColor : root.textColor
                        horizontalAlignment: Text.AlignHCenter
                        font.pixelSize: 13
                    }
                    background: Rectangle {
                        color: "transparent"
                        Rectangle {
                            anchors.fill: parent
                            visible: tbtn.checked || tbtn.hovered
                            color: root.accentColor
                            opacity: tbtn.down ? 0.28 : 0.12
                        }
                    }
                }
            }
        }

        StackLayout {
            id: stack
            currentIndex: bar.currentIndex
            Layout.fillWidth: true
            Layout.fillHeight: true
        }
    }
}

import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15

Item {
    id: root

    // Item.visible 在 Qt6 为 FINAL，不可用 property 重声明
    visible: false

    property string title: ""
    property string message: ""
    property string primaryButtonText: "确定"
    property string secondaryButtonText: "取消"
    property color backgroundColor: "#2d2d2d"
    property color textColor: "#ffffff"
    property color primaryButtonColor: "#0078d4"
    property color secondaryButtonColor: "#3a3a3a"
    
    width: parent.width
    height: parent.height
    
    // 背景遮罩
    Rectangle {
        anchors.fill: parent
        color: Qt.rgba(0, 0, 0, 0.5)
        visible: root.visible
        
        MouseArea {
            anchors.fill: parent
            onClicked: {
                root.visible = false
            }
        }
    }
    
    // 弹窗
    Rectangle {
        id: dialog
        width: 400
        height: 200
        anchors.centerIn: parent
        color: root.backgroundColor
        border.color: "#404040"
        border.width: 1
        radius: 8
        visible: root.visible
        
        ColumnLayout {
            anchors.fill: parent
            spacing: 0
            
            // 标题栏
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 48
                color: "#3a3a3a"
                
                Text {
                    anchors.centerIn: parent
                    text: root.title
                    font.pixelSize: 16
                    font.weight: Font.Medium
                    color: root.textColor
                }
            }
            
            // 消息内容（勿在 Column 子项上用 anchors.fill，会触发 QML 警告且布局错误）
            Text {
                Layout.fillWidth: true
                Layout.fillHeight: true
                topPadding: 16
                bottomPadding: 16
                leftPadding: 24
                rightPadding: 24
                text: root.message
                font.pixelSize: 14
                color: root.textColor
                wrapMode: Text.WordWrap
                verticalAlignment: Text.AlignVCenter
                horizontalAlignment: Text.AlignHCenter
            }
            
            // 按钮区域
            Row {
                Layout.alignment: Qt.AlignRight
                Layout.rightMargin: 16
                Layout.bottomMargin: 16
                Layout.topMargin: 8
                spacing: 12
                
                Button {
                    id: secondaryButton
                    text: root.secondaryButtonText
                    
                    background: Rectangle {
                        color: root.secondaryButtonColor
                        radius: 4
                    }
                    
                    contentItem: Text {
                        text: secondaryButton.text
                        color: root.textColor
                        font.pixelSize: 14
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                    }
                    
                    onClicked: {
                        root.visible = false
                    }
                }
                
                Button {
                    id: primaryButton
                    text: root.primaryButtonText
                    
                    background: Rectangle {
                        color: root.primaryButtonColor
                        radius: 4
                    }
                    
                    contentItem: Text {
                        text: primaryButton.text
                        color: "#ffffff"
                        font.pixelSize: 14
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                    }
                    
                    onClicked: {
                        root.visible = false
                    }
                }
            }
        }
    }
    
    // 显示弹窗
    function show() {
        root.visible = true
    }
    
    // 隐藏弹窗
    function hide() {
        root.visible = false
    }
}
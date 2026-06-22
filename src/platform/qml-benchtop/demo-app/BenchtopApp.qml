import QtQuick 2.15
import QtQuick.Controls 2.15

// 可执行入口：qt_add_qml_module 将文件名注册为类型「BenchtopApp」，main.cpp loadFromModule(..., "BenchtopApp")
ApplicationWindow {
    id: mainWindow

    visible: true
    width: 1280
    height: 800
    title: "QML组件库 · 上位机 V0.1"

    MainWindow {
        anchors.fill: parent
    }
}

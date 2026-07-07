import QtQuick
import QtQuick.Controls
import ec.EquipmentConnection 1.0
import qtbase

/**
 * 供 host-daemon 子进程作为 loadFromModule 根结点：根类型须为 Window。
 * 实际运行在 device 进程（如 mshost-device）；CAN/遥测与界面同属该进程。
 */
ApplicationWindow {
    width: 960
    height: 720
    visible: true
    title: qsTr("设备联通")
    color: Theme.backgroundColor

    MainView {
        anchors.fill: parent
    }
}

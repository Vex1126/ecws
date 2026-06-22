import QtQuick 2.15
import QtQuick.Controls 2.15
import "../lib_input"

// Figma: Toast（映射至 lib_input/Snackbar）
Item {
    id: root
    width: 420
    height: 120

    Snackbar {
        id: toast
        anchors.fill: parent
    }

    Button {
        anchors.centerIn: parent
        text: qsTr("显示 Toast")
        onClicked: toast.show(qsTr("操作已保存"), "", null)
    }
}

import QtQuick 2.15
import QtQuick.Controls 2.15

// Figma: PermissionCheckGroup
Column {
    id: root
    width: 260
    spacing: 6

    Text {
        text: qsTr("操作权限")
        color: "#9aa3b5"
        font.pixelSize: 12
    }
    CheckBox { text: qsTr("只读 (View)"); checked: true; font.pixelSize: 13 }
    CheckBox { text: qsTr("编辑 (Edit)"); font.pixelSize: 13 }
    CheckBox { text: qsTr("管理 (Admin)"); font.pixelSize: 13 }
}

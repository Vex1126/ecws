import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import ec.ExperimentsSeq 1.0

ColumnLayout {
    id: root

    property var host
    property int layoutWidth: 896

    readonly property var pretreatmentMethods: host ? host.pretreatmentMethods : []
    readonly property var electrodeMethods: host ? host.electrodeMethods : []
    readonly property var peripheralMethods: host ? host.peripheralMethods : []

    Layout.fillWidth: true
    spacing: 24

    function pickMethod(method) {
        if (host)
            host.pickMethod(method)
    }

    EsAddStepSpecialSection {
        Layout.fillWidth: true
        Layout.leftMargin: 24
        Layout.rightMargin: 24
        gridColumns: root.layoutWidth >= 768 ? 2 : 1
        title: qsTr("稳态预处理工序")
        iconName: "activity"
        themeColor: "#722ED1"
        badgeText: qsTr("预处理")
        methods: root.pretreatmentMethods
        onMethodTriggered: function(method) { root.pickMethod(method) }
    }

    EsAddStepSpecialSection {
        Layout.fillWidth: true
        Layout.leftMargin: 24
        Layout.rightMargin: 24
        gridColumns: root.layoutWidth >= 768 ? 2 : 1
        title: qsTr("电极活化预处理")
        iconName: "sparkles"
        themeColor: "#FA8C16"
        badgeText: qsTr("活化")
        methods: root.electrodeMethods
        onMethodTriggered: function(method) { root.pickMethod(method) }
    }

    EsAddStepSpecialSection {
        Layout.fillWidth: true
        Layout.leftMargin: 24
        Layout.rightMargin: 24
        gridColumns: root.layoutWidth >= 768 ? 2 : 1
        title: qsTr("外设联动控制")
        iconName: "rotateCw"
        themeColor: "#13C2C2"
        badgeText: qsTr("外设")
        methods: root.peripheralMethods
        onMethodTriggered: function(method) { root.pickMethod(method) }
    }
}

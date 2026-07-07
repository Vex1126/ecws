import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import ec.PrimaryUI 1.0

/**
 * 延迟加载 ec.EIS 工作区；模块缺失时不影响应用，仅打印一行告警。
 * 勿在本文件使用 import ec.EIS（由 EcEisWorkspaceShell 承担）。
 */
Item {
    id: root

    /** 由 EcHomeContent 注入，保证全应用只告警一次 */
    required property var warnOnce

    /** 经 PrimaryUI 壳加载 ec.EIS，避免直接 file: 打开 EisWorkspacePage 时 import 路径不一致 */
    readonly property url eisShellUrl: "qrc:/qt/qml/ec/PrimaryUI/qml/workspace/home/EcEisWorkspaceShell.qml"

    readonly property bool eisLoading: eisLoader.status === Loader.Null
        || eisLoader.status === Loader.Loading

    Loader {
        id: eisLoader
        anchors.fill: parent
        asynchronous: true
        source: root.eisShellUrl
        onStatusChanged: {
            if (status === Loader.Error && root.warnOnce) {
                root.warnOnce("Module ec.EIS unavailable (source: " + source + "). "
                    + "Deploy bin/ec/EIS/eisplugin.dll and libeis.dll, then rebuild eisplugin.")
            }
        }
    }

    Rectangle {
        anchors.fill: parent
        visible: root.eisLoading
        color: Theme.inesaHomeContentBg
        z: 1

        EcLoadingSpinner {
            anchors.centerIn: parent
            running: root.eisLoading
            label: qsTr("正在加载 EIS 模块…")
        }
    }

    Rectangle {
        anchors.fill: parent
        visible: eisLoader.status === Loader.Error
        z: 2
        color: Theme.inesaHomeContentBg

        ColumnLayout {
            anchors.centerIn: parent
            spacing: 12
            width: Math.min(parent.width - 48, 480)

            Label {
                Layout.fillWidth: true
                text: qsTr("EIS 模块未加载")
                font.pixelSize: 18
                font.weight: Font.Medium
                color: Theme.textPrimary
                horizontalAlignment: Text.AlignHCenter
            }
            Label {
                Layout.fillWidth: true
                text: qsTr("请构建 eisplugin，确认 bin/ec/EIS 下存在 eisplugin.dll 与 libeis.dll，然后重新启动应用。")
                wrapMode: Text.WordWrap
                color: Theme.textSecondary
                horizontalAlignment: Text.AlignHCenter
                font.pixelSize: 13
            }
        }
    }
}

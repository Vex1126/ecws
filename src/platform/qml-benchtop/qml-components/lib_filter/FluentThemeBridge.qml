import QtQuick 2.15

// 接入 FluentUI 后将 fluentTheme 设为 FluTheme，可与 ThemeManager（INESA）同步 primary/dark。
Item {
    id: root
    width: 0
    height: 0
    visible: false

    property var themeManager: null
    property var fluentTheme: null

    function sync() {
        if (!themeManager || !fluentTheme)
            return
        if (typeof themeManager.pushPaletteToExternal === "function")
            themeManager.pushPaletteToExternal(fluentTheme)
    }

    Connections {
        target: root.themeManager
        enabled: root.themeManager !== null
        function onDarkModeChanged() { root.sync() }
        function onPrimaryColorChanged() { root.sync() }
    }

    onFluentThemeChanged: Qt.callLater(sync)
    Component.onCompleted: Qt.callLater(sync)
}

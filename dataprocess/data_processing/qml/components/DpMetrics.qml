pragma Singleton

import QtQuick

QtObject {
    readonly property int borderWidth: 1
    readonly property int dividerSize: 1
    readonly property int indicatorSize: 2

    readonly property int spacingNone: 0
    readonly property int spacingXxs: 4
    readonly property int spacingXs: 6
    readonly property int spacingSm: 8
    readonly property int spacingMd: 10
    readonly property int spacingLg: 12
    readonly property int spacingXl: 16
    readonly property int spacingXxl: 20
    readonly property int spacingHeader: 18
    readonly property int pageMargin: 24

    readonly property int radiusXs: 2
    readonly property int radiusSm: 3
    readonly property int radiusMd: 6
    readonly property int radiusLg: 8
    readonly property int radiusXl: 12

    readonly property int pageHeaderHeight: 72
    readonly property int pageHeaderIconSize: 24
    readonly property int pageHeaderBackWidth: 26
    readonly property int pageHeaderBackHeight: 40

    readonly property int sidebarWidth: 288
    readonly property int infoPanelWidth: 288
    readonly property int sideHeaderHeight: 46
    readonly property int toolbarHeight: 45
    readonly property int toolbarButtonHeight: 28
    readonly property int toolbarActionWidth: 78
    readonly property int pageTabHeight: 42
    readonly property int pageTabMaxWidth: 210
    readonly property int pageTabCloseWidth: 30
    readonly property int infoTabHeight: 42

    readonly property int treeFolderRowHeight: 36
    readonly property int treeFileRowHeight: 30
    readonly property int treeActionSize: 28
    readonly property int fileDotSize: 10
    readonly property int activeDotSize: 6

    readonly property int dialogWidth: 440
    readonly property int dialogMaxHeight: 560
    readonly property int dialogVerticalMargin: 80
    readonly property int dialogHeaderHeight: 52
    readonly property int dialogFooterHeight: 58
    readonly property int formSideMargin: 20
    readonly property int formTopMargin: 16
    readonly property int formBottomPad: 24
    readonly property int formFieldSpacing: 14

    readonly property int choiceListHeight: 230
    readonly property int choiceRowHeight: 38
    readonly property int checkboxSize: 14

    readonly property int tableHeaderHeight: 32
    readonly property int tableRowHeight: 28
    readonly property int tableIndexWidth: 34
    readonly property int keyValueRowHeight: 31
    readonly property int chipHeight: 22
    readonly property int chipHorizontalPad: 28

    readonly property int toastTopMargin: 70
    readonly property int toastHeight: 32
    readonly property int toastHorizontalPad: 28
    readonly property int canvasMargin: 12
    readonly property int plotMargin: 8
    readonly property int parallelPlotMargin: 6
    readonly property int parallelMinWidth: 260
    readonly property int parallelMinHeight: 220
}

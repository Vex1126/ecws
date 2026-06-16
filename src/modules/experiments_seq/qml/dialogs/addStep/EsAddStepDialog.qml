import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Ms.MethodLibrary 1.0
import Ms.ExperimentsSeq 1.0

Popup {
    id: root

    signal methodSelected(string methodId, string name)
    signal moduleSelected(string moduleId, string name)

    property string searchQuery: ""
    property string selectedCategory: "all"
    property var methodResults: []

    readonly property color fgColor: EsDialogTheme.fgColor
    readonly property color mutedColor: EsDialogTheme.mutedColor
    readonly property color borderColor: EsDialogTheme.borderColor
    readonly property color primaryColor: EsDialogTheme.primaryColor
    readonly property color primaryTint: EsDialogTheme.primaryTint
    readonly property color accentColor: EsDialogTheme.accentColor
    readonly property color mutedBg: EsDialogTheme.mutedBg
    readonly property real iconStrokeWidth: EsDialogTheme.iconStrokeWidth

    readonly property var categories: [
        "all", "???", "???", "???", "???",
        "???", "???", "???", "???", "???"
    ]

    readonly property var categoryLabels: ({
        "all": qsTr("????"),
        "???": qsTr("???"),
        "???": qsTr("???"),
        "???": qsTr("???"),
        "???": qsTr("???"),
        "???": qsTr("???"),
        "???": qsTr("???"),
        "???": qsTr("???"),
        "???": qsTr("???"),
        "???": qsTr("???")
    })

    readonly property var pretreatmentMethods: [
        {
            id: "PRE-001",
            name: qsTr("??????"),
            nameEn: "OCP",
            description: qsTr("?????????????????????????")
        },
        {
            id: "PRE-002",
            name: qsTr("iR ???"),
            nameEn: "iR Drop Compensation",
            description: qsTr("????????EIS???????????????")
        }
    ]

    readonly property var electrodeMethods: [
        {
            id: "ELE-001",
            name: qsTr("?????"),
            nameEn: "Electrode Pretreatment",
            description: qsTr("?????????????????????????????")
        }
    ]

    readonly property var peripheralMethods: [
        {
            id: "PER-001",
            name: qsTr("??????"),
            nameEn: "RDE Speed Control",
            description: qsTr("??????????????????????")
        }
    ]

    readonly property int moduleCardHeight: 144
    readonly property int moduleCardPadding: 10
    readonly property int moduleIconGap: 6
    readonly property int moduleTitleHeight: 34
    readonly property int moduleTitleDescGap: 4
    readonly property int moduleDescHeight: 32

    function refreshMethodResults() {
        methodResults = MethodLibraryStore.filteredMethods(searchQuery, selectedCategory, "all")
    }

    function resetForm() {
        searchQuery = ""
        selectedCategory = "all"
        refreshMethodResults()
    }

    function moduleColor(colorKey) {
        switch (colorKey) {
        case "accent": return EsDialogTheme.accentColor
        case "warning": return "#FF7D00"
        case "secondary": return "#6B7C8F"
        case "success": return "#52C41A"
        default: return EsDialogTheme.primaryColor
        }
    }

    function moduleIconBg(colorKey) {
        switch (colorKey) {
        case "accent": return EsDialogTheme.accentTint
        case "warning": return "#1AFF7D00"
        case "secondary": return "#1A6B7C8F"
        case "success": return "#1A52C41A"
        default: return "#1A206DB1"
        }
    }

    function moduleHoverBg(colorKey) {
        switch (colorKey) {
        case "accent": return "#0D36CFC9"
        case "warning": return "#0DFF7D00"
        case "secondary": return "#0D6B7C8F"
        case "success": return "#0D52C41A"
        default: return EsDialogTheme.primaryTint
        }
    }

    function moduleHoverBorder(colorKey) {
        switch (colorKey) {
        case "accent": return "#8036CFC9"
        case "warning": return "#80FF7D00"
        case "secondary": return "#806B7C8F"
        case "success": return "#8052C41A"
        default: return "#80206DB1"
        }
    }

    function pickMethod(method) {
        root.methodSelected(String(method.id),
                            String(method.name) + " (" + String(method.nameEn) + ")")
        root.close()
    }

    onSearchQueryChanged: refreshMethodResults()
    onSelectedCategoryChanged: refreshMethodResults()
    onOpened: resetForm()

    Connections {
        target: MethodLibraryStore
        function onCustomMethodsChanged() { root.refreshMethodResults() }
        function onFavoritesChanged() { root.refreshMethodResults() }
    }

    modal: true
    focus: true
    closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside
    padding: 0
    width: parent ? Math.min(896, Math.round(parent.width * 0.9)) : 896
    height: parent ? Math.round(parent.height * 0.8) : 640
    x: parent ? Math.round((parent.width - width) / 2) : 0
    y: parent ? Math.round((parent.height - height) / 2) : 0

    Overlay.modal: Rectangle { color: EsDialogTheme.overlayDimHeavy }

    background: Rectangle {
        radius: EsDialogTheme.dialogRadius
        color: EsDialogTheme.dialogBg
        border.width: 1
        border.color: EsDialogTheme.borderColor
    }

    contentItem: ColumnLayout {
        spacing: 0

        EsDialogHeader {
            title: qsTr("????")
            subtitle: qsTr("???????????????")
            onCloseClicked: root.close()
        }

        EsDialogSeparator {}

        Flickable {
            id: bodyScroll
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            contentWidth: width
            contentHeight: bodyCol.implicitHeight

            ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

            ColumnLayout {
                id: bodyCol
                width: parent.width
                anchors.left: parent.left
                anchors.right: parent.right
                spacing: 24

                EsAddStepModuleGrid { host: root }

                EsAddStepSpecialSections {
                    host: root
                    layoutWidth: bodyCol.width
                }

                EsAddStepMethodLibrarySection {
                    host: root
                    layoutWidth: bodyCol.width
                }
            }
        }

        EsDialogSeparator {}

        EsDialogFooter {
            primaryVisible: false
            onCancelClicked: root.close()
        }
    }
}

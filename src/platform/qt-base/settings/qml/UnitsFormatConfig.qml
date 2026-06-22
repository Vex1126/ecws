import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import QmlBenchtop 1.0

ScrollView {
    id: root
    clip: true

    property string massUnit: "Da"
    property string timeUnit: "min"
    property string concentrationUnit: "ng/mL"
    property string temperatureUnit: "°C"
    property string pressureUnit: "mbar"
    property string ionIntensityUnit: "cps"
    property string dateFormat: "YYYY-MM-DD"
    property string timeFormat: "HH:mm:ss"
    property string decimalPlaces: "4"
    property string numberPrecision: "auto"

    readonly property string _mod: "units"

    function loadFromDb() {
        if (typeof databaseManager === "undefined" || !databaseManager) return
        var s = databaseManager.getSettingsByModule(_mod)
        if (!s) return
        massUnit = s["units.mass_unit"] || "Da"
        timeUnit = s["units.time_unit"] || "min"
        concentrationUnit = s["units.concentration_unit"] || "ng/mL"
        temperatureUnit = s["units.temperature_unit"] || "°C"
        pressureUnit = s["units.pressure_unit"] || "mbar"
        ionIntensityUnit = s["units.ion_intensity_unit"] || "cps"
        dateFormat = s["units.date_format"] || "YYYY-MM-DD"
        timeFormat = s["units.time_format"] || "HH:mm:ss"
        decimalPlaces = s["units.decimal_places"] || "4"
        numberPrecision = s["units.number_precision"] || "auto"
    }

    function saveToDb() {
        if (typeof databaseManager === "undefined" || !databaseManager) return false
        databaseManager.setSetting("units.mass_unit", massUnit)
        databaseManager.setSetting("units.time_unit", timeUnit)
        databaseManager.setSetting("units.concentration_unit", concentrationUnit)
        databaseManager.setSetting("units.temperature_unit", temperatureUnit)
        databaseManager.setSetting("units.pressure_unit", pressureUnit)
        databaseManager.setSetting("units.ion_intensity_unit", ionIntensityUnit)
        databaseManager.setSetting("units.date_format", dateFormat)
        databaseManager.setSetting("units.time_format", timeFormat)
        databaseManager.setSetting("units.decimal_places", decimalPlaces)
        databaseManager.setSetting("units.number_precision", numberPrecision)
        return true
    }

    Component.onCompleted: loadFromDb()

    ColumnLayout {
        width: root.availableWidth - 20
        spacing: Theme.spacingXL

        Text {
            Layout.fillWidth: true
            text: "单位与格式"
            font.pixelSize: Theme.fontSizeH3
            font.bold: true
            color: Theme.textPrimary
        }
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 1
            color: Theme.borderColor
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: Theme.spacingL

            Text {
                Layout.fillWidth: true
                text: "测量单位"
                font.pixelSize: Theme.fontSizeSmall + 2
                font.bold: true
                color: Theme.textPrimary
            }
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 1
                color: Theme.borderColor
            }

            GridLayout {
                Layout.fillWidth: true
                columns: 2
                columnSpacing: Theme.spacingL
                rowSpacing: Theme.spacingM

                FormComboBox {
                    Layout.fillWidth: true
                    label: "质量单位"
                    model: ["Da", "g/mol", "ppm"]
                    currentIndex: Math.max(0, ["Da", "g/mol", "ppm"].indexOf(root.massUnit))
                    textRole: ""
                    onActivated: function(idx) { root.massUnit = ["Da", "g/mol", "ppm"][idx] }
                }
                FormComboBox {
                    Layout.fillWidth: true
                    label: "时间单位"
                    model: ["min", "s", "h"]
                    currentIndex: Math.max(0, ["min", "s", "h"].indexOf(root.timeUnit))
                    textRole: ""
                    onActivated: function(idx) { root.timeUnit = ["min", "s", "h"][idx] }
                }
                FormComboBox {
                    Layout.fillWidth: true
                    label: "浓度单位"
                    model: ["ng/mL", "μg/mL", "mg/L", "mol/L"]
                    currentIndex: Math.max(0, ["ng/mL", "μg/mL", "mg/L", "mol/L"].indexOf(root.concentrationUnit))
                    textRole: ""
                    onActivated: function(idx) { root.concentrationUnit = ["ng/mL", "μg/mL", "mg/L", "mol/L"][idx] }
                }
                FormComboBox {
                    Layout.fillWidth: true
                    label: "温度单位"
                    model: ["°C", "°F", "K"]
                    currentIndex: Math.max(0, ["°C", "°F", "K"].indexOf(root.temperatureUnit))
                    textRole: ""
                    onActivated: function(idx) { root.temperatureUnit = ["°C", "°F", "K"][idx] }
                }
                FormComboBox {
                    Layout.fillWidth: true
                    label: "压力单位"
                    model: ["mbar", "bar", "psi", "Pa"]
                    currentIndex: Math.max(0, ["mbar", "bar", "psi", "Pa"].indexOf(root.pressureUnit))
                    textRole: ""
                    onActivated: function(idx) { root.pressureUnit = ["mbar", "bar", "psi", "Pa"][idx] }
                }
                FormComboBox {
                    Layout.fillWidth: true
                    label: "离子强度单位"
                    model: ["cps", "counts", "%"]
                    currentIndex: Math.max(0, ["cps", "counts", "%"].indexOf(root.ionIntensityUnit))
                    textRole: ""
                    onActivated: function(idx) { root.ionIntensityUnit = ["cps", "counts", "%"][idx] }
                }
            }

            Text {
                Layout.fillWidth: true
                Layout.topMargin: Theme.spacingL
                text: "格式设置"
                font.pixelSize: Theme.fontSizeSmall + 2
                font.bold: true
                color: Theme.textPrimary
            }
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 1
                color: Theme.borderColor
            }

            GridLayout {
                Layout.fillWidth: true
                columns: 2
                columnSpacing: Theme.spacingL
                rowSpacing: Theme.spacingM

                FormComboBox {
                    Layout.fillWidth: true
                    label: "日期格式"
                    model: ["YYYY-MM-DD", "YYYYMMDD", "DD/MM/YYYY"]
                    currentIndex: Math.max(0, ["YYYY-MM-DD", "YYYYMMDD", "DD/MM/YYYY"].indexOf(root.dateFormat))
                    textRole: ""
                    onActivated: function(idx) { root.dateFormat = ["YYYY-MM-DD", "YYYYMMDD", "DD/MM/YYYY"][idx] }
                }
                FormComboBox {
                    Layout.fillWidth: true
                    label: "时间格式"
                    model: ["HH:mm:ss", "HHmmss", "hh:mm A"]
                    currentIndex: Math.max(0, ["HH:mm:ss", "HHmmss", "hh:mm A"].indexOf(root.timeFormat))
                    textRole: ""
                    onActivated: function(idx) { root.timeFormat = ["HH:mm:ss", "HHmmss", "hh:mm A"][idx] }
                }
                FormTextField {
                    id: decimalField
                    Layout.fillWidth: true
                    label: "小数位数"
                    text: root.decimalPlaces
                }
                Binding { target: root; property: "decimalPlaces"; value: decimalField.text }
                FormComboBox {
                    Layout.fillWidth: true
                    label: "数值显示精度"
                    model: ["auto", "scientific", "fixed"]
                    currentIndex: Math.max(0, ["auto", "scientific", "fixed"].indexOf(root.numberPrecision))
                    textRole: ""
                    onActivated: function(idx) { root.numberPrecision = ["auto", "scientific", "fixed"][idx] }
                }
            }
            Text {
                Layout.fillWidth: true
                text: "auto:自动选择 | scientific: 科学计数法 | fixed:固定小数"
                font.pixelSize: Theme.fontSizeCaption
                color: Theme.textSecondary
            }
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 1
            color: Theme.borderColor
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.topMargin: Theme.spacingXL
            spacing: Theme.spacingM

            IconButton {
                iconName: "refresh"
                text: "恢复默认"
                backgroundColor: "#757575"
                onClicked: {
                    if (typeof databaseManager !== "undefined" && databaseManager)
                        databaseManager.removeSettingsByModule(root._mod)
                    loadFromDb()
                }
            }
            Item { Layout.fillWidth: true }
            FigmaButton {
                text: "取消"
                onClicked: loadFromDb()
            }
            IconButton {
                iconName: "save"
                text: "应用设置"
                onClicked: {
                    if (saveToDb()) loadFromDb()
                }
            }
        }
    }
}

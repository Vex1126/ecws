import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qtbase
import ec.EIS 1.0

Item {
    id: root

    required property var host
    property Component datasetPageComponent: null
    property Component fittingPageComponent: null
    property Component simulationPageComponent: null

    property alias fittingPageLoader: fittingPageLoader
    property alias simulationPageLoader: simulationPageLoader

    Rectangle {
        anchors.fill: parent
        color: Theme.inesaHomeContentBg

        ColumnLayout {
            anchors.fill: parent
            spacing: 0

            Item {
                Layout.fillWidth: true
                Layout.preferredHeight: 44

                EisUnderlineTabBar {
                    anchors.fill: parent
                    anchors.leftMargin: 20
                    tabs: [qsTr("数据集"), qsTr("拟合"), qsTr("仿真")]
                    currentIndex: host.currentMainTabIndex
                    onTabClicked: function(index) { host.handleMainTabSelected(index) }
                }
            }

            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true

                Loader {
                    anchors.fill: parent
                    active: host.currentMainTabIndex === 0
                    sourceComponent: root.datasetPageComponent
                }

                Loader {
                    id: fittingPageLoader
                    anchors.fill: parent
                    active: host.currentMainTabIndex === 1
                    sourceComponent: root.fittingPageComponent
                    onLoaded: host.activateFitCircuitPreview()
                }

                Loader {
                    id: simulationPageLoader
                    anchors.fill: parent
                    active: host.currentMainTabIndex === 2
                    sourceComponent: root.simulationPageComponent
                    onLoaded: host.activateSimulationCircuitPreview()
                }
            }
        }
    }
}

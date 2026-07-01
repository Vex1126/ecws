import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Bentchtop.Theme 1.0
import Bentchtop.Pages 1.0 as PlatformPages

Item {
    id: root
    anchors.fill: parent
    property bool showTitleBar: true

    Component.onCompleted: {
        if (typeof auditBackend !== "undefined" && auditBackend)
            auditBackend.refreshRecords()
    }

    Rectangle {
        anchors.fill: parent
        color: Theme.auditPageBackground
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        PlatformPages.ModulePageHeader {
            Layout.fillWidth: true
            visible: root.showTitleBar
            showIcon: false
            showOperator: false
            title: qsTr("安全审计")
        }

        PlatformPages.AuditCategoryTabBar {
            Layout.fillWidth: true
            Layout.preferredHeight: Metrics.auditCategoryTabHeight
        }

        PlatformPages.AuditFilterBar {
            Layout.fillWidth: true
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 0

            PlatformPages.AuditTreePanel {
                Layout.preferredWidth: auditBackend.treePanelWidth
                Layout.minimumWidth: 140
                Layout.maximumWidth: 400
                Layout.fillHeight: true
            }

            PlatformPages.AuditSplitHandle {
                vertical: true
                Layout.fillHeight: true
                dragCaptureHost: root
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 0

                PlatformPages.AuditStatsBar {
                    Layout.fillWidth: true
                }

                PlatformPages.AuditRecordTable {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    onReviewRequested: function(record) {
                        reviewDialog.openDialog(record.recordId, record.isReviewed)
                    }
                }

                PlatformPages.AuditSplitHandle {
                    vertical: false
                    Layout.fillWidth: true
                    dragCaptureHost: root
                }

                PlatformPages.AuditDetailPanel {
                    Layout.fillWidth: true
                    Layout.preferredHeight: auditBackend.detailPanelHeight
                }
            }
        }
    }

    PlatformPages.AuditReviewDialog {
        id: reviewDialog
        anchors.fill: parent
    }
}

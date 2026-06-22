import QtQuick
import QmlBenchtop 1.0

Item {
    id: roleManagementData

    property var roleList: []
    property var functionList: []
    property var permissionGroups: [
        { name: "仪器控制权限", items: [
            { label: "联机/脱机", checked: true },
            { label: "调谐校准", checked: true },
            { label: "硬件参数配置", checked: true },
            { label: "紧急停机", checked: true }
        ]},
        { name: "方法编辑权限", items: [
            { label: "新建/编辑定量方法", checked: true }
        ]}
    ]

    function loadRoles() {
        if (typeof databaseManager !== "undefined" && databaseManager) {
            roleList = databaseManager.listRoles(false) || []
        } else {
            roleList = []
        }
    }

    function loadFunctions() {
        if (typeof databaseManager !== "undefined" && databaseManager) {
            functionList = databaseManager.listFunctions(-1, "", false) || []
        } else {
            functionList = []
        }
    }
}

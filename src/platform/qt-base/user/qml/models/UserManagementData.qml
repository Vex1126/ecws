import QtQuick
import QmlBenchtop 1.0

Item {
    id: userManagementData

    property alias userList: _userList
    ListModel {
        id: _userList
    }

    function loadUsers() {
        if (typeof databaseManager === "undefined" || !databaseManager) return
        var arr = databaseManager.listUsersWithRole(false) || []
        _userList.clear()
        for (var i = 0; i < arr.length; i++) {
            var row = arr[i]
            var statusText = (row.status === "enabled" || row.status === "启用") ? "启用" : "禁用"
            var createDate = row.gmt_created || ""
            if (createDate && createDate.length >= 10) createDate = createDate.slice(0, 10)
            _userList.append({
                user_uid: row.user_uid,
                username: row.username || "",
                name: row.full_name || "",
                role: row.role_name || "",
                department: row.department || "",
                status: statusText,
                email: row.email || "",
                phone: row.phone || "",
                createDate: createDate,
                lastLogin: row.lastLogin || ""
            })
        }
    }
}

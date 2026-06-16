pragma Singleton
import QtQuick

QtObject {
    function badgeInfo(type, methodId) {
        var mid = String(methodId || "")
        if (mid.indexOf("PRE-") === 0) return ({ label: qsTr("预处理"), color: "#722ED1", icon: "activity" })
        if (mid.indexOf("ELE-") === 0) return ({ label: qsTr("活化"), color: "#FA8C16", icon: "sparkles" })
        if (mid.indexOf("PER-") === 0) return ({ label: qsTr("外设"), color: "#13C2C2", icon: "rotateCw" })
        switch (String(type || "")) {
        case "wait": return ({ label: "Wait", color: "#36CFC9", icon: "clock" })
        case "loop": return ({ label: "Loop", color: "#FF7D00", icon: "repeat" })
        case "pause": return ({ label: "Pause", color: "#86909C", icon: "pause" })
        case "ti-to": return ({ label: "TI/TO", color: "#00B42A", icon: "zap" })
        case "step": return ({ label: "Step", color: "#165DFF", icon: "trendingUp" })
        default: return ({ label: qsTr("方法"), color: "#165DFF", icon: "flaskConical" })
        }
    }
}

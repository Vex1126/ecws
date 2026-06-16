import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Ms.ExperimentsSeq 1.0

ColumnLayout {
    id: panelRoot

    property var host

    Layout.fillWidth: true
    spacing: 16

    EsSpecialMethodPre001Panel {
        visible: panelRoot.host && panelRoot.host.methodId === "PRE-001"
        host: panelRoot.host
    }
    EsSpecialMethodPre002Panel {
        visible: panelRoot.host && panelRoot.host.methodId === "PRE-002"
        host: panelRoot.host
    }
    EsSpecialMethodEle001Panel {
        visible: panelRoot.host && panelRoot.host.methodId === "ELE-001"
        host: panelRoot.host
    }
    EsSpecialMethodPer001Panel {
        visible: panelRoot.host && panelRoot.host.methodId === "PER-001"
        host: panelRoot.host
    }
}

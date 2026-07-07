import QtQuick
import ec.MethodLibrary 1.0

Item {
    id: root

    property string diagramId: ""

    implicitWidth: 360
    implicitHeight: 320

    readonly property bool hasDiagram: diagramId.length > 0
    readonly property url diagramSource: hasDiagram
                                       ? MethodLibraryStore.diagramUrl(diagramId)
                                       : ""

    Rectangle {
        anchors.fill: parent
        radius: 8
        color: "#FAFAFA"
        border.width: 1
        border.color: "#E8E8E8"
    }

    Image {
        id: diagramImage
        anchors.fill: parent
        anchors.margins: 12
        source: root.diagramSource
        fillMode: Image.PreserveAspectFit
        asynchronous: false
        mipmap: true
        visible: root.hasDiagram && status === Image.Ready
    }
}

import QtQuick
import QtQuick.Layouts
import qtbase
import QmlBenchtop 1.0

Rectangle {
    id: root

    default property alias contentData: contentRow.data

    property color cardColor: "#f7fbff"
    property color borderLineColor: "#d7e8ff"
    property int innerMargin: 6

    Layout.fillWidth: true
    radius: Theme.radiusSmall + 2
    color: cardColor
    border.color: borderLineColor
    implicitHeight: contentRow.implicitHeight + innerMargin * 2

    RowLayout {
        id: contentRow
        anchors.fill: parent
        anchors.margins: root.innerMargin
        spacing: Theme.spacingS + 2
    }
}

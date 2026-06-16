import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Ms.ExperimentsSeq 1.0

RadioButton {
    id: control
    property var host
    property bool alignWithLabelTop: true
    readonly property real outerSize: 14
    readonly property real innerSize: 8

    Layout.preferredWidth: outerSize
    Layout.preferredHeight: outerSize
    Layout.alignment: alignWithLabelTop ? Qt.AlignTop : Qt.AlignVCenter
    Layout.topMargin: alignWithLabelTop ? 2 : 0
    spacing: 0
    padding: 0

    indicator: Item {
        implicitWidth: control.outerSize
        implicitHeight: control.outerSize
        x: control.leftPadding + (control.availableWidth - width) / 2
        y: control.topPadding + (control.availableHeight - height) / 2

        Rectangle {
            anchors.fill: parent
            radius: width / 2
            color: "transparent"
            border.width: 1.5
            border.color: control.checked ? (host ? host.primaryColor : EsDialogTheme.primaryColor) : (host ? host.borderColor : EsDialogTheme.borderColor)
        }
        Rectangle {
            anchors.centerIn: parent
            width: control.innerSize
            height: control.innerSize
            radius: width / 2
            color: host ? host.primaryColor : EsDialogTheme.primaryColor
            visible: control.checked
        }
    }

    contentItem: Item { implicitWidth: 0; implicitHeight: 0 }
}

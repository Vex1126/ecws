import QtQuick
import Ms.MethodLibrary 1.0

Item {
    id: root

    property bool filled: false
    property color color: "#86909C"
    property real size: 16
    property real strokeWidth: 2

    width: size
    height: size

    Image {
        anchors.centerIn: parent
        width: root.size * 0.85
        height: root.size * 0.85
        source: "data:image/svg+xml;utf8," + root.svgContent()
        fillMode: Image.PreserveAspectFit
        sourceSize: Qt.size(48, 48)
    }

    function svgContent() {
        var hex = colorToHex(root.color)
        var fill = root.filled ? hex : "none"
        return '<?xml version="1.0"?><svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="'
                + fill + '" stroke="' + hex + '" stroke-width="' + String(root.strokeWidth)
                + '" stroke-linecap="round" stroke-linejoin="round"><polygon points="12 2 15.09 8.26 22 9.27 17 14.14 18.18 21.02 12 17.77 5.82 21.02 7 14.14 2 9.27 8.91 8.26 12 2"/></svg>'
    }

    function colorToHex(c) {
        function comp(v) {
            var h = Math.round(v * 255).toString(16)
            return h.length === 1 ? "0" + h : h
        }
        return "#" + comp(c.r) + comp(c.g) + comp(c.b)
    }
}

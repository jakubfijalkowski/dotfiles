import QtQuick
import qs

// On/off switch for a drawer header.
Rectangle {
    id: root

    property bool checked: false
    property color tint: Theme.blue
    signal toggled()

    width: 38
    height: 20
    radius: height / 2
    color: Theme.chipBg(tint, checked)
    border.width: 1
    border.color: Theme.chipBorder(tint, checked)

    Behavior on color { ColorAnimation { duration: Theme.stateDuration; easing.type: Easing.InOutQuad } }
    Behavior on border.color { ColorAnimation { duration: Theme.stateDuration; easing.type: Easing.InOutQuad } }

    Rectangle {
        width: 14
        height: 14
        radius: 7
        y: 3
        x: root.checked ? root.width - width - 3 : 3
        color: root.checked ? root.tint : Theme.overlay1

        Behavior on x {
            NumberAnimation {
                duration: Theme.springDuration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theme.curveSpring
            }
        }
        Behavior on color { ColorAnimation { duration: Theme.stateDuration; easing.type: Easing.InOutQuad } }
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: root.toggled()
    }
}

import Quickshell
import QtQuick
import qs
import qs.modules

// Top bar on the primary monitor.
PanelWindow {
    id: bar

    screen: Screens.primary

    anchors {
        top: true
        left: true
        right: true
    }
    implicitHeight: Theme.barHeight
    color: "transparent"

    Rectangle {
        anchors.fill: parent
        color: Theme.barBg
    }

    Workspaces {
        anchors.left: parent.left
        anchors.leftMargin: 3
        anchors.verticalCenter: parent.verticalCenter
    }

    MprisModule {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.verticalCenter: parent.verticalCenter
    }

    Row {
        anchors.right: parent.right
        anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        spacing: Theme.moduleSpacing

        Yubikey {}
        Updates {}
        Pkgs {}
        FailedUnits {}
        Brain {}
        AgentUsage {}
        Tailscale {}
        BluetoothModule {}
        Volume {}
        BatteryModule {}
        ClockDate {}
        ClockTime {}
        Notifications {}
        TrayModule {}
        PowerButton {}
    }
}

import QtQuick
import Launcher
Window {
    width: mainScreen.width
    height: mainScreen.height
    minimumWidth: mainScreen.width
    maximumWidth: mainScreen.width
    minimumHeight: mainScreen.height
    maximumHeight: mainScreen.height
    visible: true
    title: "TiltOSC Launcher"
    property bool settingsReady: false
    Screen01 {
        id: mainScreen
        anchors.centerIn: parent

        Component.onCompleted: {
            mainScreen.textInput.text = backendManager.receivePort.toString()
            mainScreen.onscreen_lstick.checked = !backendManager.useDigitalLstick
            mainScreen.onscreen_rstick.checked = backendManager.useDigitalRstick
            mainScreen.invert_y_axis.checked = backendManager.invertYAxis
            mainScreen.enable_controller_input.checked = backendManager.controllerEnabled
            mainScreen.network_indicator.text = backendManager.localIp + ":" + backendManager.receivePort.toString() // The IP and port with a colon
            settingsReady = true
        }
    }
    function applyCurrentSettings() {
        if (!settingsReady)
            return
        backendManager.applySettings(
            parseInt(mainScreen.textInput.text),
            !mainScreen.onscreen_lstick.checked,
            mainScreen.onscreen_rstick.checked,
            mainScreen.invert_y_axis.checked,
            mainScreen.enable_controller_input.checked
        )
    }
    Connections {
        target: mainScreen.start_backend
        function onClicked() {
            backendManager.startBackend()
        }
    }
    Connections {
        target: mainScreen.kill_backend
        function onClicked() {
            console.log("Stop button clicked!")
            backendManager.stopBackend()
        }
    }
    Connections {
        target: mainScreen.save_settings
        function onClicked() {
            backendManager.saveSettings(
                parseInt(mainScreen.textInput.text),
                !mainScreen.onscreen_lstick.checked,
                mainScreen.onscreen_rstick.checked,
                mainScreen.invert_y_axis.checked,
                mainScreen.enable_controller_input.checked
            )
        }
    }
    Connections {
        target: mainScreen.onscreen_lstick
        function onToggled() { applyCurrentSettings() }
    }
    Connections {
        target: mainScreen.onscreen_rstick
        function onToggled() { applyCurrentSettings() }
    }
    Connections {
        target: mainScreen.invert_y_axis
        function onToggled() { applyCurrentSettings() }
    }
    Connections {
        target: mainScreen.enable_controller_input
        function onToggled() { applyCurrentSettings() }
    }
    Connections {
        target: mainScreen.textInput
        function onEditingFinished() { applyCurrentSettings() }
    }
}

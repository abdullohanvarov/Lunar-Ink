import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.components as PC
import org.kde.plasma.plasma5support as P5
PlasmoidItem {
    function localArgument(file) {
        const path = decodeURIComponent(Qt.resolvedUrl(file).toString().slice(7))
        return "'" + path.replace(/'/g, "'\\''") + "'"
    }
    preferredRepresentation: fullRepresentation
    toolTipMainText: "Screen Translate"
    toolTipSubText: "Select a region · Recognized text goes to Gemini"
    P5.DataSource {
        id: launcher
        engine: "executable"
        connectedSources: []
        onNewData: function(source,data) {disconnectSource(source)}
    }
    fullRepresentation: PC.ToolButton {
        Layout.minimumWidth:36
        Layout.preferredWidth:36
        Layout.maximumWidth:36
        Accessible.name:"Screen Translate"
        onClicked:launcher.connectSource("/bin/bash " + localArgument("launch"))
        contentItem: Item {
            Image {
                anchors.centerIn:parent
                width:22;height:22;sourceSize.width:44;sourceSize.height:44
                source:"translate.svg"
                scale:parent.parent.down ? .92 : parent.parent.hovered ? 1.07 : 1
                Behavior on scale {NumberAnimation {duration:90}}
            }
        }
    }
}

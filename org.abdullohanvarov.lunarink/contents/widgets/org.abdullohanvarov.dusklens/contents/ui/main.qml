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
    toolTipMainText: "Search Screen"
    toolTipSubText: "Send the selected area to Google Lens in Firefox"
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
        Accessible.name:"Search Screen"
        onClicked:launcher.connectSource("/usr/bin/python3 -I " + localArgument("search.py"))
        contentItem: Item {
            Image {
                anchors.centerIn:parent
                width:22;height:22;sourceSize.width:44;sourceSize.height:44
                source:"lens.svg"
                scale:parent.parent.down ? .92 : parent.parent.hovered ? 1.07 : 1
                Behavior on scale {NumberAnimation {duration:90}}
            }
        }
    }
}

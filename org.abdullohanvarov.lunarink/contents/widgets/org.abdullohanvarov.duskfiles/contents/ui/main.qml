import QtQuick
import QtCore
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.components as PC
import org.kde.kirigami as K
PlasmoidItem {
    id: root
    toolTipMainText: "Files"
    toolTipSubText: "Open a folder in Dolphin"
    preferredRepresentation: compactRepresentation
    compactRepresentation: PC.ToolButton {
        Layout.minimumWidth: 88
        Layout.preferredWidth: 88
        Layout.maximumWidth: 88
        activeFocusOnTab: true
        Accessible.name: "Files"
        checked: root.expanded
        onPressed: root.expanded = !root.expanded
        contentItem: RowLayout {
            spacing: 5
            K.Icon { source:"folder"; Layout.preferredHeight:18; Layout.preferredWidth:18 }
            PC.Label { text:"Files"; font.weight:Font.Medium }
            K.Icon { source:root.expanded?"arrow-up":"arrow-down"; Layout.preferredHeight:11; Layout.preferredWidth:11 }
        }
    }
    fullRepresentation: ColumnLayout {
        Layout.minimumWidth: 228
        Layout.preferredWidth: 228
        Layout.maximumWidth: 228
        Layout.minimumHeight: 240
        Layout.preferredHeight: 240
        Layout.maximumHeight: 240
        spacing: 0
        Repeater {
            model: [
                ["Home","user-home","Home"],
                ["Projects","folder-development","Projects"],
                ["Downloads","folder-download","Downloads"],
                ["Documents","folder-documents","Documents"],
                ["Pictures","folder-pictures","Pictures"],
                ["Desktop","user-desktop","Desktop"]
            ]
            delegate: PC.ItemDelegate {
                required property var modelData
                Layout.fillWidth: true
                Layout.fillHeight: true
                text: modelData[0]
                icon.name: modelData[1]
                icon.width: 22; icon.height: 22
                onClicked: {
                    let path = modelData[2]
                    if (Qt.openUrlExternally(StandardPaths.writableLocation(StandardPaths.HomeLocation).toString() + "/" + (path==="Home"?"":path))) root.expanded=false
                }
            }
        }
    }
}

import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import org.kde.plasma.plasmoid

// Only style this panel. Keep the tray's original delegates and click handlers.
Item {
    id: style
    property Item panel
    property Item tray
    readonly property Item grid: tray?.visibleLayout ?? null
    readonly property Item arrow: grid?.parent?.children[1] ?? null
    Timer {
        interval: 500; running: !!style.panel && !style.tray; repeat: true
        property int tries: 0
        onTriggered: {
            for (const child of style.panel.children) {
                if (child.applet?.internalSystray?.visibleLayout) {
                    style.tray = child.applet.internalSystray
                    const cfg = style.tray.plasmoid.configuration
                    if (cfg.lunarInkTray === true) return
                    cfg.iconSpacing=3
                    return
                }
            }
            if (++tries >= 16) stop()
        }
    }
    readonly property bool customize: !!tray && tray.plasmoid.configuration.lunarInkTray !== true
    // A pair of lavender sliders over the expander. Pointer events pass through.
    Binding {
        target: style.arrow
        property: "opacity"
        value: 0
        when: style.customize && !!style.arrow && style.arrow.iconSize !== undefined
    }
    Column {
        parent: style.arrow?.parent?.parent ?? style
        visible: style.customize && !!style.arrow?.visible && style.arrow.iconSize !== undefined
        x: (style.arrow?.x ?? 0) + ((style.arrow?.width ?? 0)-16)/2
        y: (parent.height-height)/2
        spacing: 5
        Repeater {
            model: 2
            delegate: Rectangle {
                required property int index
                width: 16; height: 2; radius: 1; color: "#cba6f7"
                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 6; height: 6; radius: 3
                    x: (parent.index === 0) !== !!style.tray?.systemTrayState?.expanded ? 2 : 8
                    Behavior on x { NumberAnimation { duration: 110 } }
                    color: "#1e1e2e"; border.color: parent.color; border.width: 2
                }
            }
        }
    }
    Instantiator {
        model: style.customize ? style.grid?.model ?? null : null
        delegate: Item {
            id: tile
            required property int index
            required property var model
            readonly property bool nativeApp: model.itemType === "StatusNotifier"
            readonly property Item itemRef: style.grid?.itemAtIndex(index)?.item ?? null
            readonly property Item icon: itemRef?.iconContainer ?? null
            readonly property bool battery: itemRef?.itemId === "org.kde.plasma.battery"
            parent: style.grid ?? style
            x: index * (style.grid?.cellWidth ?? 0)
            width: style.grid?.cellWidth ?? 0
            height: style.grid?.cellHeight ?? 0
            z: 4
            Rectangle {
                visible: tile.nativeApp && tile.index>0 && style.grid?.itemAtIndex(tile.index-1)?.model?.itemType !== "StatusNotifier"
                anchors.verticalCenter: parent.verticalCenter
                width: 1; height: 14; color: "#585572"
            }
            Binding {
                target: tile.icon
                property: "scale"
                value: 0.82
                when: tile.nativeApp && !!tile.icon
            }
            Rectangle {
                id: mask
                width: tile.icon?.width ?? 0; height: tile.icon?.height ?? 0
                radius: 6; visible: false; layer.enabled: true
            }
            Component {
                id: effect
                MultiEffect { maskEnabled: true; maskSource: mask; maskThresholdMin: 0.5 }
            }
            Binding { target: tile.icon; property: "layer.effect"; value: effect; when: tile.nativeApp && !!tile.icon }
            Binding { target: tile.icon; property: "layer.enabled"; value: true; when: tile.nativeApp && !!tile.icon }
            readonly property var info: itemRef?.applet?.compactRepresentationItem
            readonly property bool showLevel: battery && !!info?.hasInternalBatteries
            Binding { target: tile.icon; property: "opacity"; value: 0; when: tile.showLevel && !!tile.icon }
            Column {
                visible: tile.showLevel
                anchors.centerIn: parent; spacing: 1
                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    color: "#313145"; width: 21; height: 10; radius: 3; border.color: "#cba6f7"
                    Rectangle { x:2; y:2; height:6; radius:1; width: 17*(tile.info?.batteryPercent ?? 0)/100; color:"#cba6f7" }
                    Rectangle { x:22; y:3; width:2; height:4; radius:1; color:"#cba6f7" }
                }
                Text { text: (tile.info?.batteryPercent ?? 0)+"%"; font.pixelSize: 11; color:"#cdd6f4" }
            }
        }
    }
}

import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.ksysguard.sensors as Sensors
import org.kde.plasma.private.batterymonitor
import org.kde.plasma.private.battery
PlasmoidItem {
 id: root
 width:312; height:120
 Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
 preferredRepresentation: fullRepresentation
 Sensors.Sensor {id:cpu; sensorId:"cpu/all/usage";updateRateLimit:4000}
 Sensors.Sensor {id:ram; sensorId:"memory/physical/usedPercent";updateRateLimit:5000}
 BatteryControlModel {id:bat}
 Timer {interval:8000;running:true;onTriggered:console.info("Dusk System ready",cpu.value,ram.value,bat.percent)}
 fullRepresentation: Item {
  Layout.preferredWidth:312;Layout.preferredHeight:120
  Row {
   anchors.centerIn:parent; spacing:24
   Repeater {
    model:3
    delegate:Column {
     required property int index
     readonly property var reading: index===0?cpu.value:index===1?ram.value:bat.percent
     readonly property int percent: reading==null||!isFinite(reading)?-1:Math.round(reading)
     width:72;spacing:6
     Text {anchors.horizontalCenter:parent.horizontalCenter;text:["CPU","RAM","BAT"][index];font.family:"Noto Sans Display";font.pixelSize:12;font.letterSpacing:2;font.weight:Font.DemiBold;color:"#dfd6fa"}
     Text {anchors.horizontalCenter:parent.horizontalCenter;text:percent<0?"–":percent+"%";font.family:"Liberation Serif";font.pixelSize:26;color:"#fff5ed"}
     Rectangle {
      width:parent.width;height:3;radius:1.5;color:"#55cdd6f4"
      Rectangle {height:3;radius:1.5;width:parent.width*Math.max(0,Math.min(100,percent))/100;color:["#cba6f7","#b4befe","#f5c2c7"][index]}
     }
    }
   }
  }
 }
}

import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as Kirigami
PlasmoidItem {
 id: root
 width:312; height:120
 Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
 preferredRepresentation: fullRepresentation
 property string degrees: "–"
 property string conditions: "Updating…"
 property string symbol: "weather-none-available"
 property bool busyNow: false
 property bool stale: false
 toolTipMainText: "London • Open-Meteo"
 toolTipSubText: stale ? "Weather unavailable. Click to retry." : "Click to refresh • Data by Open-Meteo"
 function updateWeather() {
  if (busyNow) return
  busyNow=true
  const request = new XMLHttpRequest()
  request.open("GET","https://api.open-meteo.com/v1/forecast?latitude=51.5072&longitude=-0.1276&current=temperature_2m,weather_code,is_day")
  request.onreadystatechange=function(){
   if(request.readyState!==XMLHttpRequest.DONE) return
   busyNow=false
   try {
    if(request.status!==200) throw Error("offline")
    const d=JSON.parse(request.responseText).current
    if(typeof d.temperature_2m!=="number") throw Error("empty")
    const c=d.weather_code, night=d.is_day?"":"-night"
    const info=c===0?["Clear","clear"+night]:c<3?["Partly cloudy","few-clouds"+night]:c===3?["Overcast","overcast"]:c<50?["Fog","fog"]:c<60?["Drizzle","showers-scattered"]:c<70?["Rain","showers"]:c<80?["Snow","snow"]:c<85?["Showers","showers"]:c<90?["Snow showers","snow"]:["Thunderstorm","storm"]
    symbol="weather-"+info[1]
    degrees=Math.round(d.temperature_2m)+"°C"
    conditions=info[0]
    stale=false
    console.info("Dusk Weather ready",degrees,conditions)
   } catch(e){stale=true;conditions=degrees==="–"?"Offline":"Last reading"}
  }
  request.send()
 }
 Component.onCompleted: updateWeather()
 Timer {interval:root.stale?300000:1800000;running:true;repeat:true;onTriggered:root.updateWeather()}
 fullRepresentation: Item {
  Layout.preferredWidth:312; Layout.preferredHeight:120
  Row {
   anchors.centerIn: parent;spacing:18
   Kirigami.Icon {source:root.symbol;width:46;height:46;anchors.verticalCenter:parent.verticalCenter;color:"#f5e0dc";isMask:false}
   Column {
    spacing:4
    Text {text:"LONDON";font.family:"Noto Sans Display";font.letterSpacing:3;font.pixelSize:13;font.weight:Font.DemiBold;color:"#dfd6fa"}
    Row {
     spacing:12
     Text {text:root.degrees;font.family:"Liberation Serif";font.pixelSize:34;color:"#fff5ed"}
     Text {text:root.conditions;anchors.verticalCenter:parent.verticalCenter;font.pixelSize:15;color:"#eee9ff"}
    }
   }
  }
  TapHandler {onTapped:root.updateWeather()}
 }
}

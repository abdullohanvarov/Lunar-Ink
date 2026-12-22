import QtQuick
import org.kde.plasma.plasma5support as Support
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
PlasmoidItem {
    id: root
    // Plasma saves only plugin IDs. Register these local, bundled KPackages
    // when applying Desktop Layout, so Plasma can find them after logout.
    Support.DataSource {
        id: packages
        engine: "executable"
        connectedSources: []
        property var queue: ["duskfiles","dusknotes","duskchat","dusktranslate","dusklens","spacer","duskweather","duskmeters","lunardate"]
        function registerNext() {
            if (!queue.length) return
            const folder = decodeURIComponent(Qt.resolvedUrl("../../../org.abdullohanvarov." + queue.shift()).toString().slice(7))
            if (!folder.includes("/plasma/look-and-feel/org.abdullohanvarov.lunarink/contents/widgets/")) return
            const arg = "'" + folder.replace(/'/g, "'\\''") + "'"
            connectSource("/usr/bin/kpackagetool6 --type Plasma/Applet --install " + arg)
        }
        Component.onCompleted: {
            const script = decodeURIComponent(Qt.resolvedUrl("../../../../register-artwork.py").toString().slice(7))
            if (script.endsWith("/plasma/look-and-feel/org.abdullohanvarov.lunarink/contents/register-artwork.py"))
                connectSource("/usr/bin/python3 -I '" + script.replace(/'/g, "'\\''") + "'")
        }
        onNewData: function(source, data) {
            disconnectSource(source)
            if (data["exit code"] !== 0) console.warn("Lunar Ink widget registration:", data.stderr)
            Qt.callLater(registerNext)
        }
    }
    width: 468; height: 180
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    preferredRepresentation: fullRepresentation
    fullRepresentation: Item {
        id: face
        Layout.minimumWidth: 240
        Layout.minimumHeight: 100
        Layout.preferredWidth: 468
        Layout.preferredHeight: 180
        property date today: new Date()
        Timer { interval: 60000; running: face.visible; repeat: true; onTriggered: face.today = new Date() }
        onVisibleChanged: if (visible) today = new Date()
        Item {
            anchors.centerIn: parent
            width:468; height:180
            scale: Math.min(face.width/width,face.height/height)
            Canvas {
                width:170; height:36; y:6
                anchors.horizontalCenter: parent.horizontalCenter
                onPaint: {
                    const c=getContext("2d")
                    c.clearRect(0,0,width,height)
                    c.fillStyle="#ffe8ce"
                    c.beginPath()
                    c.arc(85,18,13,0.25,4.45)
                    c.quadraticCurveTo(79,22,97.6,21.2)
                    c.fill()
                    c.fillStyle="#f3e6ff"
                    for(const x of [51,119]){
                        c.beginPath(); c.moveTo(x,12); c.quadraticCurveTo(x,18,x+5,18)
                        c.quadraticCurveTo(x,18,x,24);c.quadraticCurveTo(x,18,x-5,18)
                        c.quadraticCurveTo(x,18,x,12);c.fill()
                    }
                    for(const x of [27,143,94]){c.beginPath();c.arc(x,x===94?9:18,1.5,0,Math.PI*2);c.fill()}
                }
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                y:39; height:82; width:454; verticalAlignment:Text.AlignVCenter; horizontalAlignment:Text.AlignHCenter
                text: Qt.formatDate(face.today,"dddd")
                font.family:"Liberation Serif";font.italic:true;font.pixelSize:72; font.letterSpacing:1
                fontSizeMode: Text.HorizontalFit;minimumPixelSize:38
                color:"#faf7ff";style:Text.Raised;styleColor:"#88302749"
            }
            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                y:132; spacing:15
                Repeater {
                    model:3
                    delegate: Item {
                        required property int index
                        width:index===1?label.implicitWidth:36; height:22
                        Rectangle {visible:index!==1;anchors.centerIn:parent;width:36;height:1;color:"#ac8dbc"}
                        Text {
                            id:label;visible:index===1;anchors.centerIn:parent
                            text: Qt.formatDate(face.today,"dd MMMM yyyy").toUpperCase()
                            font.family:"Noto Sans Display";font.pixelSize:15;font.weight:Font.DemiBold;font.letterSpacing:3
                            color:"#e4dcff";style:Text.Normal
                        }
                    }
                }
            }
        }
    }
}

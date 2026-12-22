import QtQuick
import QtQuick.Layouts
import org.kde.plasma.components as PC
ColumnLayout {
    id:page
    required property var host
    property string confirm:""
    onVisibleChanged: {confirm="";search.clear()}
    spacing:10
    RowLayout {
        PC.ToolButton {icon.name:"go-previous";Accessible.name:"Back";onClicked:page.host.browsing=false}
        PC.Label {text:"Chats";font.pixelSize:19;font.weight:Font.DemiBold;Layout.fillWidth:true}
        PC.ToolButton {text:"New chat";icon.name:"list-add";onClicked:page.host.newChat()}
    }
    PC.TextField {id:search;Layout.fillWidth:true;placeholderText:"Search chat titles";onTextChanged:page.confirm=""}
    ListView {
        id:list
        Layout.fillWidth:true;Layout.fillHeight:true
        clip:true;spacing:7
        model:page.visible?page.host.archive.filter(c=>c.title.toLowerCase().includes(search.text.trim().toLowerCase())):[]
        PC.ScrollBar.vertical:PC.ScrollBar {}
        PC.Label {anchors.centerIn:parent;visible:!list.count;text:search.text?"No matches":"No saved chats yet";opacity:.7}
        delegate:Rectangle {
            id:row
            required property var modelData
            width:list.width-8;height:64;radius:15
            color:hit.containsMouse?"#424055":page.host.threadId===modelData.id?"#39334e":"#2b2b3c"
            MouseArea {
                id:hit;anchors.fill:parent;hoverEnabled:true;cursorShape:Qt.PointingHandCursor
                onClicked:page.host.openChat(row.modelData.id)
            }
            RowLayout {
                anchors.fill:parent;anchors.margins:9
                ColumnLayout {
                    Layout.fillWidth:true;spacing:3
                    PC.Label {Layout.fillWidth:true;text:row.modelData.title;textFormat:Text.PlainText;font.weight:Font.DemiBold;elide:Text.ElideRight}
                    PC.Label {Layout.fillWidth:true;opacity:.7;font.pixelSize:12;text:Qt.formatDateTime(new Date(row.modelData.time),"MMM d, hh:mm")+"   ·   "+row.modelData.count+" messages"}
                }
                PC.ToolButton {
                    text:page.confirm===row.modelData.id?"Delete?":""
                    icon.name:"edit-delete"
                    Accessible.name:"Delete chat"
                    onClicked:{const key=row.modelData.id;if(page.confirm===key){page.confirm="";page.host.removeChat(key)}else page.confirm=key}
                }
            }
        }
    }
    PC.Label {text:"Saved on this device";opacity:.65;font.pixelSize:12;Layout.alignment:Qt.AlignHCenter}
}

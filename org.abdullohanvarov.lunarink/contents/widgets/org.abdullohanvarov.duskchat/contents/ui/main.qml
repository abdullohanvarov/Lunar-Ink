import QtQuick
import QtQuick.Layouts
import QtCore
import org.kde.plasma.plasmoid
import org.kde.plasma.components as PC
import org.kde.plasma.plasma5support as P5

PlasmoidItem {
    function localArgument(file) {
        const path = decodeURIComponent(Qt.resolvedUrl(file).toString().slice(7))
        return "'" + path.replace(/'/g, "'\\''") + "'"
    }
    id: root
    preferredRepresentation: compactRepresentation
    property bool manage:false
    property bool browsing:false
    property string threadId:""
    property var archive:[]
    property var drafts:({})
    Settings {
        id:history
        location:StandardPaths.writableLocation(StandardPaths.GenericDataLocation)+"/dusk-chat/history.ini"
    }
    function saveChat(){
        if(!turns.length)return
        if(!threadId)threadId=Date.now().toString(36)+Math.random().toString(36).slice(2,9)
        let title=turns[0].parts[0].text.replace(/\s+/g," ").trim().slice(0,110)
        let entry={id:threadId,title:title,time:Date.now(),count:turns.length}
        archive=[entry].concat(archive.filter(c=>c.id!==threadId))
        history.setValue("chat_"+threadId,JSON.stringify(turns))
        history.setValue("index",JSON.stringify(archive))
        history.setValue("last",threadId)
        history.sync()
    }
    function openChat(id){
        if(busy)return
        const saved=id?JSON.parse(history.value("chat_"+id,"[]")):[]
        if(threadId)drafts[threadId]=draft
        threadId=id
        turns=saved
        draft=drafts[id]||""
        failure=saved.length && saved[saved.length-1].role==="user"?"No answer yet. Retry with the selected model.":""
        history.setValue("last",id)
        history.sync()
        browsing=false
    }
    function newChat(){openChat("")}
    function removeChat(id){
        if(threadId===id){openChat("");browsing=true}
        delete drafts[id]
        archive=archive.filter(c=>c.id!==id)
        history.setValue("chat_"+id,"")
        history.setValue("index",JSON.stringify(archive))
        history.sync()
    }
    property var profiles:[{id:"0000000000000001",name:"Personal",provider:"Gemini",model:"gemini-3.1-flash-lite"}]
    property string active:"0000000000000001"
    readonly property var current:profiles.find(v=>v.id===active)||profiles[0]
    Settings {id:prefs;location:StandardPaths.writableLocation(StandardPaths.ConfigLocation)+"/dusk-chat-profiles.ini"}
    Component.onCompleted:{
        let data=JSON.parse(prefs.value("accounts","null"))
        if(data?.list?.length){profiles=data.list;active=data.active}
        archive=JSON.parse(history.value("index","[]"))
        const last=history.value("last","")
        if(last && archive.some(c=>c.id===last))openChat(last)
    }
    function persist() {
        prefs.setValue("accounts",JSON.stringify({list:profiles,active:active}))
        prefs.sync()
    }
    function selectProfile(id){
        if(id===active)return
        active=id
        persist()
    }
    function updateProfiles(list,id,removed){
        profiles=list
        selectProfile(id)
        persist()
    }
    property bool pinned: false
    property bool busy: false
    property string draft: ""
    property string failure: ""
    property var turns: []
    property double token: Date.now()
    hideOnWindowDeactivate: !pinned
    toolTipMainText: "Dusk Chat"
    toolTipSubText: "Saved locally"
    Settings {
        id: store
        location: StandardPaths.writableLocation(StandardPaths.RuntimeLocation)+"/duskchat-"+root.token+".ini"
    }
    function send(retry) {
        if (busy || (!retry && !draft.trim())) return
        if (!retry) {
            if(failure && turns.length && turns[turns.length-1].role==="user")turns=turns.slice(0,-1)
            turns=turns.concat([{role:"user",parts:[{text:draft.trim()}]}])
            draft=""
        }
        failure=""
        busy=true
        saveChat()
        store.setValue("payload",encodeURIComponent(JSON.stringify({turns:turns.slice(-11),profile:current})))
        store.sync()
        io.connectSource("/usr/bin/python3 -I "+localArgument("bridge.py")+" "+token+" "+Date.now())
    }
    P5.DataSource {
        id: io
        engine: "executable"
        connectedSources: []
        onNewData: function(source,data) {
            disconnectSource(source)
            root.busy=false
            try {
                let r=JSON.parse(data.stdout)
                if (r.reply) {root.turns=root.turns.concat([{role:"model",parts:[{text:r.reply}]}]);root.saveChat()}
                else root.failure=r.error
            } catch(e) { root.failure="Could not reach the provider. Please retry." }
        }
    }
    compactRepresentation: PC.ToolButton {
        Layout.minimumWidth:78
        Layout.preferredWidth:78
        Layout.maximumWidth:78
        Accessible.name:"Chat"
        checked:root.expanded
        onPressed:root.expanded=!root.expanded
        contentItem:Row {
            spacing:6
            leftPadding:4
            Image {anchors.verticalCenter:parent.verticalCenter;source:"star.svg";width:19;height:19;sourceSize.width:38;sourceSize.height:38}
            PC.Label {anchors.verticalCenter:parent.verticalCenter;text:"Chat";font.weight:Font.Medium}
        }
    }
    fullRepresentation:Item {
        id:panel
        Layout.minimumWidth:350
        Layout.preferredWidth:438
        Layout.minimumHeight:454
        Layout.preferredHeight:520
        History {anchors.fill:parent;anchors.margins:8;host:root;visible:root.browsing}
        Profiles {id:settings;anchors.fill:parent;anchors.margins:8;host:root;visible:root.manage}
        ColumnLayout {
        anchors.fill:parent;anchors.margins:6
        visible:!root.manage && !root.browsing
        spacing:12
        component ActionButton:PC.ToolButton {
            display:PC.ToolButton.IconOnly
            Accessible.name:text
            PC.ToolTip.text:text
            PC.ToolTip.visible:hovered
        }
        RowLayout {
            PC.ToolButton {
                Layout.maximumWidth:panel.width-154
                enabled:!root.busy
                Accessible.name:"Switch or edit profiles"
                onClicked:root.manage=true
                contentItem:RowLayout {
                    spacing:8
                    Image {source:"star.svg";sourceSize.width:20;sourceSize.height:20}
                    PC.Label {text:root.current.name;font.pixelSize:16;font.weight:Font.DemiBold;textFormat:Text.PlainText;elide:Text.ElideRight;Layout.fillWidth:true}
                    PC.Label {text:"⌄";color:"#c5bfdd";font.pixelSize:17}
                }
            }
            Item {Layout.fillWidth:true}
            ActionButton {text:"Chat history";icon.name:"view-history";enabled:!root.busy;onClicked:root.browsing=true}
            ActionButton {text:"Keep open";icon.name:"window-pin";checked:root.pinned;onClicked:root.pinned=!root.pinned}
            ActionButton {text:"New chat";icon.name:"document-new";enabled:!root.busy;onClicked:{root.newChat();editor.forceActiveFocus()}}
        }
        Item {
            Layout.fillWidth:true
            Layout.fillHeight:true
            Column {
                anchors.centerIn:parent
                visible:!root.turns.length
                spacing:10
                Image {anchors.horizontalCenter:parent.horizontalCenter;source:"star.svg";sourceSize.width:52;sourceSize.height:52}
                PC.Label {anchors.horizontalCenter:parent.horizontalCenter;text:"What’s on your mind?";font.pixelSize:22;font.weight:Font.DemiBold}
                PC.Label {anchors.horizontalCenter:parent.horizontalCenter;text:"Enter to send   ·   Shift + Enter for a new line";opacity:0.65}
            }
            ListView {
                id: feed
                anchors.fill:parent
                clip:true
                spacing:14
                model:root.turns
                PC.ScrollBar.vertical:PC.ScrollBar {}
                onCountChanged:Qt.callLater(()=>{feed.forceLayout();if(count) feed.positionViewAtIndex(count-1,ListView.Beginning)})
                delegate:Rectangle {
                    required property var modelData
                    readonly property bool mine:modelData.role==="user"
                    width:mine?Math.min(feed.width-40,Math.max(68,measure.advanceWidth+26)):feed.width-10
                    x:mine?feed.width-width-8:0
                    TextMetrics {id:measure;font:editor.font;text:modelData.parts[0].text.slice(0,120)}
                    height:answer.implicitHeight+20
                    radius:17
                    color:mine?"#464060":"transparent"
                    Answer {
                        id:answer
                        anchors {left:parent.left;right:parent.right;top:parent.top;margins:11}
                        ink:mine ? editor.color : "#e1e5fa"
                        prose:editor.font
                        markdown: !mine
                        message:modelData.parts[0].text
                    }
                }
            }
        }
        RowLayout {
            visible:root.busy || !!root.failure
            PC.BusyIndicator {visible:root.busy;running:visible;Layout.preferredWidth:20;Layout.preferredHeight:20}
            PC.Label {Layout.fillWidth:true;wrapMode:Text.Wrap;text:root.busy?"Thinking…":root.failure}
            PC.Button {visible:!!root.failure;text:"Retry";onClicked:root.send(true)}
        }
        Rectangle {
            Layout.fillWidth:true
            Layout.preferredHeight:Math.min(132,Math.max(52,editor.implicitHeight+12))
            radius:21;color:"#303043";border.width:1;border.color:editor.activeFocus?"#776397":"#47465a"
            PC.ScrollView {
                anchors {left:parent.left;right:send.left;top:parent.top;bottom:parent.bottom;leftMargin:12;topMargin:6;bottomMargin:6;rightMargin:5}
                PC.TextArea {
                    id:editor
                    placeholderText:"Ask anything…"
                    background:Item {}
                    color:"#edf0ff"
                    verticalAlignment:TextEdit.AlignVCenter
                    font.pixelSize:14
                    text:root.draft
                    onTextChanged:root.draft=text
                    wrapMode:TextEdit.Wrap
                    Keys.priority:Keys.BeforeItem
                    Keys.onPressed:event=>{
                        if ((event.key===Qt.Key_Return || event.key===Qt.Key_Enter) && !(event.modifiers & Qt.ShiftModifier)) {
                            event.accepted=true
                            root.send(false)
                        }
                    }
                    Component.onCompleted:if(root.expanded)forceActiveFocus()
                }
            }
            PC.ToolButton {
                id:send
                anchors {right:parent.right;bottom:parent.bottom;rightMargin:9;bottomMargin:9}
                width:34;height:34
                Accessible.name:"Send"
                enabled:!!root.draft.trim() && !root.busy
                background:Rectangle {radius:17;color:send.enabled?(send.hovered?"#dcc5ff":"#cba6f7"):"#4b495e"}
                contentItem:Text {text:"↑";font.pixelSize:22;font.weight:Font.Bold;color:send.enabled?"#262239":"#c3bfd6";horizontalAlignment:Text.AlignHCenter;verticalAlignment:Text.AlignVCenter}
                onClicked:{root.send(false);editor.forceActiveFocus()}
            }
        }
        }
        Connections {
            target:root
            function onBrowsingChanged(){if(!root.browsing && root.expanded)Qt.callLater(()=>{feed.positionViewAtEnd();editor.forceActiveFocus()})}
            function onManageChanged(){if(!root.manage && root.expanded)Qt.callLater(()=>editor.forceActiveFocus())}
            function onExpandedChanged(){
                if(root.expanded){if(!root.manage)Qt.callLater(()=>editor.forceActiveFocus())}
                else {root.pinned=false;root.browsing=false;if(!settings.saving){settings.reset();root.manage=false}}
            }
        }
    }
}

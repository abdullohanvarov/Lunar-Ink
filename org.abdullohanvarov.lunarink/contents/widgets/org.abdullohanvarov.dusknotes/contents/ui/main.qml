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
    property bool hold:false
    property bool listing:false
    property bool busy:false
    property bool ready:false
    property bool dirty:false
    property bool pinned:false
    property string current:""
    property string body:""
    property string hash:""
    property string query:""
    property string message:""
    property string after:""
    property var notes:[]
    property int revision:0
    property int sent:0
    property int serial:0
    property string operation:""
    signal refreshEditor()
    readonly property var shown: notes.filter(n=>n.body.toLowerCase().includes(query.trim().toLowerCase()))
        .sort((a,b)=>Number(b.pin)-Number(a.pin)||b.time-a.time)
    hideOnWindowDeactivate: !hold
    toolTipMainText:"Quick Notes"
    toolTipSubText:"Write in Documents/Notes"
    Settings { id:legacy;location:StandardPaths.writableLocation(StandardPaths.ConfigLocation)+"/dusk-quicknotes.ini" }
    Settings { id:store;location:StandardPaths.writableLocation(StandardPaths.ConfigLocation)+"/dusk-notes-request.ini" }
    P5.DataSource {
        id:io
        engine:"executable"
        connectedSources:[]
        onNewData:function(source,data) {
            disconnectSource(source)
            if (!root.busy) return
            try {
                if (data["exit code"]!==0) throw Error("access")
                root.receive(JSON.parse(data.stdout))
            } catch(e) {
                root.busy=false
                root.after=""
                root.message="File error · Retry"
                console.warn("Dusk Notes file operation failed",root.operation)
            }
        }
    }
    function send(op) {
        if(busy) return
        busy=true
        operation=op
        sent=revision
        message=""
        let q={op:op,time:Date.now(),id:current,hash:hash}
        if(op==="save"){q.body=body;q.pin=pinned}
        if(op==="migrate")q.notes=JSON.parse(legacy.value("notes","[]"))
        store.setValue("payload",encodeURIComponent(JSON.stringify(q)))
        store.sync()
        io.connectSource("/usr/bin/python3 -I "+localArgument("files.py")+" "+(++serial))
    }
    function showNote(n) {
        current=n?.id||""
        body=n?.body||""
        hash=n?.hash||""
        pinned=!!n?.pin
        dirty=false
        listing=false
        query=""
        refreshEditor()
    }
    function receive(data) {
        busy=false
        store.setValue("payload","")
        store.sync()
        notes=data.notes
        ready=true
        const n=notes.find(v=>v.id===data.last)
        if(operation==="load" && !after && n && n.id===current && n.hash===hash && !dirty) return
        if(operation==="save") {
            current=n.id
            hash=n.hash
            dirty=sent!==revision
            if(data.conflict) message="External edit · saved a copy"
        } else if(operation!=="select" && !dirty) showNote(n)
        if(dirty) {Qt.callLater(flush);return}
        const action=after
        after=""
        if(action==="next")showNote(null)
        if(action==="list" && expanded)listing=true
    }
    function flush(){if(dirty && !busy)send("save")}
    function change(s,p) {
        if(!ready)return
        body=s
        pinned=p
        dirty=!!current || body.length>0
        revision++
        delay.restart()
    }
    function go(action) {
        refreshOnOpen.stop()
        after=action
        if(busy)return
        if(dirty){flush();return}
        if(action==="list"){send("load");return}
        after=""
        showNote(null)
    }
    Timer {id:delay;interval:420;onTriggered:root.flush()}
    Timer {
        id: refreshOnOpen
        interval: 120
        onTriggered: if(root.expanded && root.ready && !root.busy && !root.dirty && !root.listing && root.revision===atOpen) root.send("load")
        property int atOpen: 0
    }
    Component.onCompleted:send("migrate")
    onExpandedChanged:{
        listing=false
        if(!root.expanded){hold=false;after="";flush()}
        else if(ready && !busy && !dirty){refreshOnOpen.atOpen=revision;refreshOnOpen.restart()}
    }
    compactRepresentation: PC.ToolButton {
        Layout.minimumWidth:88
        Layout.preferredWidth:88
        Layout.maximumWidth:88
        Accessible.name:"Notes"
        checked:root.expanded
        onPressed:root.expanded=!root.expanded
        contentItem:Row {
            spacing:6
            leftPadding:4
            Image {anchors.verticalCenter:parent.verticalCenter;source:"note.svg";width:19;height:19;sourceSize.width:38;sourceSize.height:38}
            PC.Label {anchors.verticalCenter:parent.verticalCenter;text:"Notes";font.weight:Font.Medium}
        }
    }
    fullRepresentation:ColumnLayout {
        id:panel
        Layout.minimumWidth:350
        Layout.preferredWidth:400
        Layout.minimumHeight:320
        Layout.preferredHeight:440
        spacing:9
        property bool confirmDelete:false
        property bool loading:false
        function resetEditor(){
            loading=true
            confirmDelete=false
            search.text=""
            if(editor.text!==root.body)editor.text=root.body
            editor.cursorPosition=editor.length
            loading=false
            if(root.expanded)Qt.callLater(()=>{if(!root.listing)editor.forceActiveFocus()})
        }
        function edit(n){root.showNote(n);root.send("select")}
        Component.onCompleted:resetEditor()
        Connections {
            target:root
            function onRefreshEditor(){panel.resetEditor()}
            function onExpandedChanged(){panel.confirmDelete=false;if(root.expanded)panel.resetEditor()}
            function onListingChanged(){if(root.listing)Qt.callLater(()=>search.forceActiveFocus())}
        }
        component IconButton:PC.ToolButton {
            display:PC.ToolButton.IconOnly
            icon.width:18;icon.height:18
            Accessible.name:text
            PC.ToolTip.text:text
            PC.ToolTip.visible:hovered
        }
        RowLayout {
            PC.ToolButton {
                text:root.listing?"Back":"My notes"
                icon.name:root.listing?"go-previous":"view-list-details"
                enabled:root.ready
                onClicked:{if(root.listing){root.listing=false;panel.resetEditor()}else root.go("list")}
            }
            Item {Layout.fillWidth:true}
            IconButton {text:"Open Notes folder";icon.name:"folder-open";onClicked:Qt.openUrlExternally(StandardPaths.writableLocation(StandardPaths.DocumentsLocation)+"/Notes")}
            IconButton {text:root.hold?"Unpin popup":"Keep open";icon.name:root.hold?"window-unpin":"window-pin";checked:root.hold;onClicked:root.hold=!root.hold}
            IconButton {icon.name:"window-close";text:"Close";onClicked:root.expanded=false}
        }
        PC.Button {
            visible:!!root.message
            text:root.message
            onClicked:{root.message="";if(root.dirty)root.flush();else root.send(root.ready?"load":"migrate")}
        }
        PC.TextField {
            id:search;visible:root.listing
            placeholderText:"Search notes"
            Layout.fillWidth:true
            onTextChanged:root.query=text
            onAccepted:if(root.shown.length)panel.edit(root.shown[0])
        }
        Item {
            visible:root.listing
            Layout.fillHeight:true;Layout.fillWidth:true
            Column {
                anchors.centerIn:parent;spacing:10
                visible:root.ready && !root.shown.length
                PC.Label {anchors.horizontalCenter:parent.horizontalCenter;color:"#b4befe";font.pixelSize:18;text:root.notes.length?"No matches":"No notes yet"}
                PC.Label {anchors.horizontalCenter:parent.horizontalCenter;opacity:0.8;text:root.notes.length?"Try another search.":"Go back to start writing."}
            }
            ListView {
                anchors.fill:parent; clip:true;spacing:6
                model:root.shown
                PC.ScrollBar.vertical: PC.ScrollBar {}
                delegate: PC.ItemDelegate {
                    id:card
                    required property var modelData
                    width:ListView.view.width-10;height:72
                    onClicked:panel.edit(modelData)
                    background:Rectangle {radius:11;color:card.hovered?"#45475a":"#313244"}
                    contentItem:ColumnLayout {
                        spacing:3
                        RowLayout {
                            PC.Label {
                                Layout.fillWidth:true;font.weight:Font.DemiBold;color:"#f5f5ff"
                                text:(card.modelData.pin?"★  ":"")+(card.modelData.body.trim().split("\n")[0]||"Untitled")
                                elide:Text.ElideRight;textFormat:Text.PlainText;maximumLineCount:1
                            }
                            PC.Label {font.pixelSize:11;color:"#b4befe";text:Qt.formatDateTime(new Date(card.modelData.time),"d MMM  HH:mm")}
                        }
                        PC.Label {
                            Layout.fillWidth:true;color:"#bac2de";elide:Text.ElideRight;textFormat:Text.PlainText;maximumLineCount:1
                            text:card.modelData.body.trim().split("\n").slice(1).join(" ")||""
                        }
                    }
                }
            }
        }
        Rectangle {
            visible:!root.listing
            Layout.fillWidth:true;Layout.fillHeight:true
            color:"#181825";radius:12
            border.color:editor.activeFocus?"#8889bc":"#45475a"
            PC.ScrollView {
                anchors.fill:parent;anchors.margins:9
                contentWidth:availableWidth
                PC.TextArea {
                    id:editor
                    enabled:root.ready && !(root.busy && root.operation==="delete")
                    placeholderText:"Write a note…"
                    wrapMode:TextEdit.Wrap
                    textFormat:TextEdit.PlainText
                    selectByMouse:true
                    color:"#e5e6fa"
                    font.pixelSize:15
                    background:Item {}
                    onTextChanged:if(!panel.loading && root.ready) {
                        panel.confirmDelete=false
                        root.change(text,root.pinned)
                    }
                    Keys.onPressed:event=>{
                        if(event.key===Qt.Key_Return && (event.modifiers & Qt.ControlModifier)) {
                            root.go("next")
                            event.accepted=true
                        }
                    }
                }
            }
        }
        RowLayout {
            visible:!root.listing && !panel.confirmDelete
            IconButton {
                enabled:root.body.length>0
                text:root.pinned?"Unpin note":"Pin note to top"
                checked:root.pinned
                icon.name:"bookmarks"
                onClicked:root.change(root.body,!root.pinned)
            }
            IconButton {enabled:!!root.current && !root.busy && !root.dirty;icon.name:"edit-delete";text:"Delete note";onClicked:panel.confirmDelete=true}
            PC.Label {Layout.fillWidth:true;horizontalAlignment:Text.AlignHCenter;opacity:0.8;font.pixelSize:12
                text:root.dirty?"Saving…":root.current?"Saved · .txt":"New note"}
            PC.Button {
                text:"Next  →"
                enabled:root.ready && !(root.busy && root.operation==="delete")
                highlighted:true
                PC.ToolTip.text:"Save and start a new note (Ctrl+Enter)"
                PC.ToolTip.visible:hovered
                onClicked:root.go("next")
            }
        }
        RowLayout {
            visible:panel.confirmDelete && !root.listing
            PC.Label {text:"Delete this note?";Layout.fillWidth:true;color:"#f5c2c7"}
            PC.Button {text:"Cancel";onClicked:panel.confirmDelete=false}
            PC.Button {text:"Delete";onClicked:{panel.confirmDelete=false;root.send("delete")}}
        }
    }
}

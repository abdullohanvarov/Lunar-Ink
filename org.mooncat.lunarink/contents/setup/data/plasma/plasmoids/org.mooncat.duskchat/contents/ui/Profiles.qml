import QtQuick
import QtQuick.Layouts
import org.kde.plasma.components as PC
import org.kde.kirigami as K

ColumnLayout {
    id: page
    required property var host
    property var editing: null
    property var candidate: null
    property bool removing: false
    property string error: ""
    property bool confirm: false
    property alias saving: wallet.saving
    readonly property var providers:["Gemini","OpenAI","Anthropic","OpenRouter","Groq","DeepSeek","Z.AI"]
    readonly property var suggestions: ["gemini-3.1-flash-lite","gpt-4.1-mini","claude-sonnet-4-6","openai/gpt-4.1-mini","openai/gpt-oss-20b","deepseek-chat","glm-5.3-flash"]
    spacing:12
    function edit(profile) {
        editing=profile||{}
        nameField.text=profile?.name||""
        provider.currentIndex=Math.max(0,providers.indexOf(profile?.provider||"Gemini"))
        modelField.text=profile?.model||suggestions[provider.currentIndex]
        keyField.clear()
        error=""
        confirm=false
        Qt.callLater(()=>nameField.forceActiveFocus())
    }
    function reset() {keyField.clear();editing=null;error="";confirm=false}
    function save(remove) {
        const name=nameField.text.trim(), model=modelField.text.trim(), secret=keyField.text.trim()
        const id=editing.id||Date.now().toString(16)+Math.random().toString(16).slice(2,12)
        if(!remove) {
            if(!name||!model||(!editing.id&&!secret)){error="Enter a name, model ID and API key.";return}
            if(host.profiles.some(v=>v.id!==id && v.name.toLowerCase()===name.toLowerCase())){error="Choose a different profile name.";return}
            if(!/^[a-zA-Z0-9][a-zA-Z0-9_./:+@-]{0,159}$/.test(model)||model.includes("..")){error="Check the model ID.";return}
            if(secret && /\s/.test(secret)){error="The key contains spaces.";return}
        }
        candidate={id:id,name:name,model:model,provider:provider.currentText}
        removing=remove
        error=""
        if(!remove&&!secret){finish();return}
        wallet.save(candidate.provider+"-"+id,secret,remove)
        keyField.clear()
    }
    function finish() {
        let list=host.profiles.slice()
        let i=list.findIndex(v=>v.id===candidate.id)
        if(removing)list.splice(i,1)
        else if(i<0)list.push(candidate)
        else list[i]=candidate
        host.updateProfiles(list,removing?(host.active===candidate.id?list[0].id:host.active):candidate.id,removing?candidate.id:"")
        reset()
        host.manage=removing
    }
    Vault {id:wallet;onComplete:ok=>{if(ok)page.finish();else page.error="Unlock KDE Wallet and retry."}}
    RowLayout {
        PC.ToolButton {icon.name:"go-previous";Accessible.name:"Back";enabled:!page.saving;onClicked:{if(page.editing)page.reset();else page.host.manage=false}}
        PC.Label {text:page.editing?(page.editing.id?"Edit profile":"Add profile"):"Profiles";font.pixelSize:18;font.weight:Font.DemiBold;Layout.fillWidth:true}
        PC.ToolButton {visible:!page.editing;text:"Add";icon.name:"list-add";onClicked:page.edit(null)}
    }
    ListView {
        id:profiles
        visible:!page.editing
        Layout.fillWidth:true;Layout.fillHeight:true
        clip:true;spacing:7
        model:page.host.profiles
        PC.ScrollBar.vertical:PC.ScrollBar {}
        delegate:Rectangle {
            id:entry
            required property var modelData
            readonly property bool selected:modelData.id===page.host.active
            width:profiles.width-8;height:66;radius:16
            color:pick.containsMouse?"#424055":selected?"#39334e":"#2b2b3c"
            MouseArea {
                id:pick;anchors.fill:parent;hoverEnabled:true;cursorShape:Qt.PointingHandCursor
                onClicked:{page.host.selectProfile(entry.modelData.id);page.host.manage=false}
            }
            RowLayout {
                anchors.fill:parent;anchors.margins:10;spacing:10
                K.Icon {source:entry.selected?"emblem-checked":"user-identity";isMask:true;color:entry.selected?"#cba6f7":"#9398b4";implicitWidth:20;implicitHeight:20}
                ColumnLayout {
                    spacing:2;Layout.fillWidth:true
                    PC.Label {text:entry.modelData.name;font.weight:Font.DemiBold;Layout.fillWidth:true;elide:Text.ElideRight;textFormat:Text.PlainText}
                    PC.Label {text:entry.modelData.provider+"  ·  "+entry.modelData.model;opacity:.7;Layout.fillWidth:true;elide:Text.ElideMiddle;font.pixelSize:12;textFormat:Text.PlainText}
                }
                PC.ToolButton {icon.name:"document-edit";Accessible.name:"Edit "+entry.modelData.name;onClicked:page.edit(entry.modelData)}
            }
        }
    }
    ColumnLayout {
        visible:!!page.editing
        Layout.fillWidth:true;Layout.fillHeight:true
        spacing:7
        enabled:!page.saving
        PC.Label {text:"Display name";font.weight:Font.Medium}
        PC.TextField {id:nameField;Layout.fillWidth:true;placeholderText:"Personal, Work, Study…";maximumLength:40}
        PC.Label {text:"Provider"}
        PC.ComboBox {id:provider;Layout.fillWidth:true;model:page.providers;enabled:!page.editing?.id;onActivated:{modelField.text=page.suggestions[currentIndex];keyField.clear()}}
        PC.Label {text:"Model ID  ·  editable"}
        PC.TextField {id:modelField;Layout.fillWidth:true;placeholderText:"Exact model ID from your provider";maximumLength:160}
        PC.Label {text:page.editing?.id?"Replace API key":"API key"}
        PC.TextField {
            id:keyField;Layout.fillWidth:true;echoMode:TextInput.Password
            placeholderText:page.editing?.id?"Leave blank to keep the saved key":"Paste your key"
            onAccepted:page.save(false)
        }
        PC.Label {Layout.fillWidth:true;wrapMode:Text.Wrap;text:page.error||"Keys stay in KDE Wallet. Switching models keeps this chat.";color:page.error?"#f38ba8":"#a6adc8";font.pixelSize:12}
        Item {Layout.fillHeight:true}
        RowLayout {
            PC.ToolButton {visible:!!page.editing?.id && page.host.profiles.length>1;text:page.confirm?"Confirm removal":"Remove";onClicked:{if(page.confirm)page.save(true);else page.confirm=true}}
            Item {Layout.fillWidth:true}
            PC.Button {text:page.saving?"Saving…":"Save & use";highlighted:true;onClicked:page.save(false)}
        }
    }
    PC.Label {visible:!page.editing;Layout.fillWidth:true;wrapMode:Text.Wrap;opacity:.68;text:"Switch models in this chat. Your next message and up to 10 prior messages go to the selected provider."}
}

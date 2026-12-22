import QtQuick
import org.kde.plasma.workspace.dbus as D

QtObject {
    id: vault
    readonly property D.int64 windowId: 0
    property D.int32 handle: 0
    property D.dbusMessage message
    property var pending: null
    property bool saving: false
    signal complete(bool ok)
    function call(member,args,done) {
        message={service:"org.kde.kwalletd6",path:"/modules/kwalletd6",iface:"org.kde.KWallet",member:member,arguments:args}
        let reply=D.SessionBus.asyncCall(message)
        pending=reply
        message={service:"",path:"",member:"",arguments:[]}
        function finish() {
            reply.finished.disconnect(finish)
            pending=null
            done(reply.isError ? -1 : Number(reply.value.value ?? reply.value))
        }
        reply.finished.connect(finish)
        if(reply.isFinished) finish()
    }
    function save(entry,key,remove) {
        if(saving)return
        saving=true
        const app="Dusk Chat"
        call("open",["kdewallet",windowId,app],h=>{
            if(h<0){saving=false;complete(false);return}
            handle=h
            call(remove?"removeEntry":"writePassword",remove?[handle,app,entry,app]:[handle,app,entry,key,app],code=>{
                saving=false
                complete(code===0)
            })
        })
    }
}

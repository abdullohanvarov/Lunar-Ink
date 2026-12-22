import QtQuick
import QtQuick.Layouts
import org.kde.plasma.private.mpris as Mpris
import QtQuick.Controls.Basic as Controls

Item {
    id: bar
    Mpris.Mpris2Model { id: media }
    readonly property var p: media.currentPlayer
    readonly property bool playing: p?.playbackStatus === Mpris.PlaybackStatus.Playing
    readonly property bool seekable: !!p?.canSeek && p.length > 0
    visible: playing || p?.playbackStatus === Mpris.PlaybackStatus.Paused
    property var starting: null
    property var previousPlayers: []
    function toggle(player,idx) {
        if (!player) return
        cancelSwitch()
        if (player.playbackStatus===Mpris.PlaybackStatus.Playing) {
            player.Pause()
            return
        }
        if (!player.canPlay) return
        const old=[]
        for(let i=0;i<sessions.count;i++) {
            const other=sessions.itemAt(i)?.sourcePlayer
            if(other && other!==player && other.canPause && other.playbackStatus===Mpris.PlaybackStatus.Playing && !old.includes(other)) old.push(other)
        }
        previousPlayers=old
        starting=player
        media.currentIndex=idx
        timeout.restart()
        player.Play()
    }
    function cancelSwitch() {timeout.stop(); starting=null; previousPlayers=[]}
    Timer {id:timeout;interval:5000;onTriggered:bar.cancelSwitch()}
    Connections {
        target:bar.starting
        function onPlaybackStatusChanged() {
            if(bar.starting?.playbackStatus!==Mpris.PlaybackStatus.Playing) return
            for(const old of bar.previousPlayers)
                if(old?.playbackStatus===Mpris.PlaybackStatus.Playing && old.canPause) old.Pause()
            bar.cancelSwitch()
        }
    }
    Repeater {
        id:sessions
        model:media
        delegate:Item {
            required property var model
            readonly property var sourcePlayer:model.isMultiplexer?null:model.container
            visible:false
        }
    }
    Sources {id:sources;players:media;host:bar}
    onVisibleChanged: {
        if (!visible) {
            sources.close()
            if (media.currentIndex !== 0) Qt.callLater(() => { if (!bar.visible) media.currentIndex=0 })
        }
    }
    component Key: Controls.AbstractButton {
        id: key
        property string glyph
        Layout.preferredWidth: 26
        Layout.preferredHeight: 24
        Accessible.name: text
        hoverEnabled: true
        padding: 0
        background: Rectangle {
            radius: 10
            color: key.hovered || key.visualFocus ? "#494361" : "transparent"
        }
        contentItem: Item {
            Image {
                anchors.centerIn: parent
                source: key.glyph + ".svg"
                width: ["play","pause"].includes(key.glyph) ? 21 : 20
                height: width
                sourceSize: Qt.size(width*2,width*2)
                scale: key.down ? 0.90 : key.hovered ? 1.08 : 1
                Behavior on scale { NumberAnimation { duration: 95 } }
            }
        }
    }
    Rectangle {
        anchors.centerIn: parent
        width: controls.width + 14
        height: 28
        radius: 14
        color: "#34324b"
    }
    RowLayout {
        id: controls
        anchors.centerIn: parent
        width: Math.min(bar.width - 14, implicitWidth)
        height: 26
        spacing: 1
        Item {
            Layout.preferredWidth: 22
            Layout.preferredHeight: 24
            Text { anchors.centerIn:parent; text:"♫"; color:"#cba6f7"; font.pixelSize:18; visible:art.status!==Image.Ready }
            Image {
                id: art
                anchors.centerIn: parent
                width: 18; height: 18
                sourceSize: Qt.size(48,48)
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                source: bar.visible ? bar.p?.artUrl ?? "" : ""
            }
        }
        Item {
            Layout.preferredWidth: Math.min(135, Math.ceil(caption.implicitWidth)+1)
            Layout.minimumWidth: 20
            Layout.fillWidth: true
            Layout.rightMargin: 2
            Layout.leftMargin: 5
            Layout.preferredHeight: 26
            Text {
                id: caption
                anchors.fill: parent
                verticalAlignment: Text.AlignVCenter
                color: "#eeeafc"
                font.pixelSize: 13
                font.weight: Font.Medium
                textFormat: Text.PlainText
                text: (bar.p?.track || bar.p?.identity || "").replace(/\s+/g," ").trim()
                elide: Text.ElideRight
                maximumLineCount: 1
            }
            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                property bool wasOpen: false
                onPressed: wasOpen=sources.visible
                onClicked: wasOpen?sources.close():sources.open()
            }
        }
        Key {
            visible: !!bar.p?.canGoPrevious && bar.width>350
            text:"Previous"; glyph:"previous"
            onClicked:bar.p.Previous()
        }
        Key {
            visible:bar.seekable
            text:"Back 10 seconds"; glyph:"back"
            onClicked:{bar.p.Seek(-10000000)}
        }
        Key {
            text:bar.playing?"Pause":"Play"
            glyph:bar.playing?"pause":"play"
            enabled:bar.playing ? !!bar.p?.canPause : !!bar.p?.canPlay
            onClicked:bar.toggle(bar.p,media.currentIndex)
        }
        Key {
            visible:bar.seekable
            text:"Forward 10 seconds"; glyph:"forward"
            onClicked:{bar.p.Seek(10000000)}
        }
        Key {
            visible: !!bar.p?.canGoNext && bar.width>350
            text:"Next"; glyph:"next"
            onClicked:bar.p.Next()
        }
    }
}

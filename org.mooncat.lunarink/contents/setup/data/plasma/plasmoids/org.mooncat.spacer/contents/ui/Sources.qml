import QtQuick
import QtQuick.Layouts
import QtQuick.Controls.Basic as C
import org.kde.plasma.private.mpris as Mpris
import org.kde.kirigami as K

C.Popup {
    id: popup
    required property var players
    required property var host
    popupType: C.Popup.Window
    x: Math.round((parent.width-width)/2)
    y: parent.height+6
    width: 390
    height: layout.implicitHeight+32
    padding: 0
    focus: true
    closePolicy: C.Popup.CloseOnEscape | C.Popup.CloseOnPressOutside
    background: Item {}
    enter: Transition {
        ParallelAnimation {
            NumberAnimation { target: surface; property: "opacity"; from:0; to:1; duration:120 }
            NumberAnimation { target: surface; property: "scale"; from:0.94; to:1; duration:175; easing.type:Easing.OutCubic }
        }
    }
    exit: Transition {
        ParallelAnimation {
            NumberAnimation { target:surface; property:"opacity"; to:0; duration:95 }
            NumberAnimation { target:surface; property:"scale"; to:0.97; duration:105; easing.type:Easing.OutQuad }
        }
    }
    readonly property var player: host.p
    readonly property real duration: Math.max(0, player?.length || 0)
    property real elapsed: 0
    function stamp(us) {
        let s=Math.floor(Math.max(0,us)/1000000)
        let h=Math.floor(s/3600)
        return (h?h+":"+String(Math.floor(s/60)%60).padStart(2,"0"):Math.floor(s/60))+":"+String(s%60).padStart(2,"0")
    }
    function sync() {
        if (!visible || !player) return
        elapsed=player.position || 0
        if (duration>0) player.updatePosition()
    }
    onOpened: sync()
    onPlayerChanged: if (visible) Qt.callLater(sync)
    Connections {
        target:popup.visible ? popup.player : null
        function onPositionChanged() { if (!seek.pressed) popup.elapsed=popup.player.position }
        function onTrackChanged() { Qt.callLater(popup.sync) }
        function onPlaybackStatusChanged() { Qt.callLater(popup.sync) }
    }
    Timer {
        id: progressClock
        running:popup.opened && popup.host.playing && popup.duration>0 && !seek.pressed
        interval:1000;repeat:true
        property int ticks:0
        onTriggered:{
            popup.elapsed=Math.min(popup.duration,popup.elapsed+1000000*(popup.player.rate||1))
            if (++ticks%12===0) popup.player.updatePosition()
        }
    }
    Timer {id:resync;interval:220;onTriggered:popup.sync()}
    component Line: C.Slider {
        id:slide
        property color accent:"#b9a1f4"
        implicitHeight:22
        padding:0
        hoverEnabled:true
        background:Rectangle {
            x:slide.leftPadding;y:(slide.height-height)/2
            width:slide.availableWidth;height:5;radius:3;color:"#48485e"
            Rectangle {width:parent.width*slide.visualPosition;height:parent.height;radius:3;color:slide.accent}
        }
        handle:Rectangle {
            x:slide.leftPadding+slide.visualPosition*(slide.availableWidth-width)
            y:(slide.height-height)/2
            width:slide.hovered||slide.pressed?14:10;height:width;radius:7
            color:"#eeeaff";visible:slide.enabled
            Behavior on width {NumberAnimation{duration:85}}
        }
    }
    component Transport: C.AbstractButton {
        id:button
        property string glyph
        property bool primary:false
        implicitWidth:primary?50:42;implicitHeight:implicitWidth
        hoverEnabled:true
        Accessible.name:text
        opacity:enabled?1:0.32
        scale: down ? 0.91 : hovered ? 1.05 : 1
        Behavior on scale {NumberAnimation{duration:100}}
        background:Rectangle {
            radius:width/2
            color:button.primary?(button.hovered?"#584479":"#443761"):(button.hovered?"#36364a":"transparent")
        }
        contentItem:Item {
            Image {
                anchors.centerIn:parent
                width:button.primary?29:button.width<35?18:23;height:width
                sourceSize:Qt.size(58,58)
                source:button.glyph+".svg"
            }
        }
    }
    contentItem:Rectangle {
        id:surface
        transformOrigin:Item.Top
        radius:22;color:"#232334";border.color:"#454358"
        Column {
            id:layout
            x:18;y:16;width:parent.width-36
            spacing:8
            Item {
                width:layout.width;height:120
                Rectangle {
                    width:120;height:120;color:"#34324a";radius:14
                    K.Icon {anchors.centerIn:parent;width:48;height:48;source:"audio-headphones-symbolic";visible:art.status!==Image.Ready}
                    Image {
                        id:art
                        anchors.fill:parent;sourceSize:Qt.size(320,320)
                        asynchronous:true;fillMode:Image.PreserveAspectCrop;clip:true
                        source:popup.visible?popup.player?.artUrl||"":""
                    }
                    Image {anchors.fill:parent;source:"art-corners.svg";sourceSize:Qt.size(240,240)}
                }
                Column {
                    x:136;width:parent.width-x;anchors.verticalCenter:parent.verticalCenter;spacing:6
                    Text {
                        text:(popup.host.playing?"Playing":"Paused")+"  ·  "+(popup.player?.identity||"")
                        color:popup.host.playing?"#93deec":"#cbb6fc";font.pixelSize:12;font.weight:Font.Medium
                        width:parent.width;elide:Text.ElideRight;textFormat:Text.PlainText
                    }
                    Text {
                        width:parent.width;text:popup.player?.track||popup.player?.identity||""
                        maximumLineCount:3;wrapMode:Text.Wrap;elide:Text.ElideRight;textFormat:Text.PlainText
                        font.pixelSize:17;font.weight:Font.DemiBold;color:"#f3f0ff"
                    }
                    Text {
                        width:parent.width;text:popup.player?.artist||popup.player?.album||""
                        visible:text.length>0;font.pixelSize:13;color:"#bcbcd5";elide:Text.ElideRight;textFormat:Text.PlainText
                    }
                }
            }
            Item {
                width:layout.width;height:36;visible:popup.duration>0
                Line {
                    id:seek
                    width:parent.width
                    Accessible.name:"Playback position"
                    enabled:popup.host.seekable
                    to:Math.max(1,popup.duration)
                    value:Math.min(to,popup.elapsed)
                    property var owner:null
                    onPressedChanged:{
                        if(pressed) owner=popup.player
                        else if(owner && owner===popup.player && enabled) {
                            popup.elapsed=Math.round(value)
                            owner.position=popup.elapsed
                            resync.restart()
                        }
                    }
                    onMoved:if(!pressed && enabled) popup.player.position=Math.round(value)
                }
                Text {y:19;text:popup.stamp(seek.value);color:"#bcbcd5";font.pixelSize:11}
                Text {y:19;anchors.right:parent.right;text:popup.stamp(popup.duration);color:"#bcbcd5";font.pixelSize:11}
            }
            Row {
                anchors.horizontalCenter:parent.horizontalCenter;spacing:12
                Transport {anchors.verticalCenter:parent.verticalCenter;glyph:"previous";text:"Previous track";enabled:!!popup.player?.canGoPrevious;onClicked:popup.player.Previous()}
                Transport {anchors.verticalCenter:parent.verticalCenter;glyph:"back";text:"Back ten seconds";enabled:popup.host.seekable;onClicked:{popup.player.Seek(-10000000);resync.restart()}}
                Transport {primary:true;glyph:popup.host.playing?"pause":"play";text:popup.host.playing?"Pause":"Play";enabled:popup.host.playing?!!popup.player?.canPause:!!popup.player?.canPlay;onClicked:popup.host.toggle(popup.player,popup.players.currentIndex)}
                Transport {anchors.verticalCenter:parent.verticalCenter;glyph:"forward";text:"Forward ten seconds";enabled:popup.host.seekable;onClicked:{popup.player.Seek(10000000);resync.restart()}}
                Transport {anchors.verticalCenter:parent.verticalCenter;glyph:"next";text:"Next track";enabled:!!popup.player?.canGoNext;onClicked:popup.player.Next()}
            }
            RowLayout {
                width:layout.width;spacing:12
                visible:!!popup.player?.canControl && popup.player.volume>=0
                K.Icon {source:"audio-volume-low-symbolic";implicitWidth:16;implicitHeight:16;isMask:true;color:"#b9b8cf"}
                Line {
                    Layout.fillWidth:true;accent:"#89dceb"
                    Accessible.name:"Player volume"
                    value:Math.min(1,popup.player?.volume||0)
                    onMoved:popup.player.volume=value
                }
                K.Icon {source:"audio-volume-high-symbolic";implicitWidth:16;implicitHeight:16;isMask:true;color:"#b9b8cf"}
            }
            Rectangle {width:layout.width;height:1;color:"#404054"}
            RowLayout {
                width:layout.width
                Text {text:"Sources";font.pixelSize:13;font.weight:Font.DemiBold;color:"#cccbe0";Layout.fillWidth:true}
                C.AbstractButton {
                    id:autoButton
                    Accessible.name:"Follow active player"
                    onClicked:popup.players.currentIndex=0
                    implicitWidth:62;implicitHeight:24;hoverEnabled:true
                    background:Rectangle {radius:12;color:autoButton.hovered?"#514569":"#37364b"}
                    contentItem:Text {
                        horizontalAlignment:Text.AlignHCenter;verticalAlignment:Text.AlignVCenter
                        text:popup.players.currentIndex===0?"✓ Auto":"Auto"
                        color:popup.players.currentIndex===0?"#d3b7ff":"#bfc0d6";font.pixelSize:12
                    }
                }
            }
            Flickable {
                width:layout.width;height:Math.min(161,list.implicitHeight)
                contentHeight:list.implicitHeight;boundsBehavior:Flickable.StopAtBounds;clip:true
                C.ScrollBar.vertical:C.ScrollBar {policy:parent.contentHeight>parent.height?C.ScrollBar.AsNeeded:C.ScrollBar.AlwaysOff}
                Column {
                    id:list;width:parent.width;spacing:3
                    Repeater {
                        model:popup.players
                        delegate:Rectangle {
                            id:row
                            required property var model
                            required property int index
                            readonly property var player:model.container
                            readonly property bool playing:model.playbackStatus===Mpris.PlaybackStatus.Playing
                            readonly property bool current:player===popup.player
                            visible:!model.isMultiplexer && !!player
                            width:list.width;height:38;radius:11
                            color:select.hovered?"#39384f":current?"#38334f":"#2b2b3e"
                            C.AbstractButton {
                                id:select
                                anchors.fill:parent;hoverEnabled:true
                                Accessible.name:"Select "+row.model.identity
                                onClicked:popup.players.currentIndex=row.index
                                background:Item{}
                            }
                            RowLayout {
                                anchors.fill:parent;anchors.leftMargin:10;anchors.rightMargin:6;spacing:8
                                K.Icon {source:row.model.iconName||"audio-x-generic";implicitWidth:18;implicitHeight:18}
                                Text {text:row.model.identity;font.pixelSize:12;font.weight:Font.Medium;color:row.current?"#d7bcff":"#ebe8fa";Layout.maximumWidth:118;elide:Text.ElideRight;textFormat:Text.PlainText}
                                Text {text:row.model.track||"";font.pixelSize:11;color:"#afafca";Layout.fillWidth:true;elide:Text.ElideRight;textFormat:Text.PlainText}
                                Transport {
                                    implicitWidth:30;implicitHeight:30
                                    glyph:row.playing?"pause":"play"
                                    text:(row.playing?"Pause ":"Play ")+row.model.identity
                                    enabled:row.playing?row.model.canPause:row.model.canPlay
                                    onClicked:popup.host.toggle(row.player,row.index)
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}

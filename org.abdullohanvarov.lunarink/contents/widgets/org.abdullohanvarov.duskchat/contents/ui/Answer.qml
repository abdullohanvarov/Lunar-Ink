import QtQuick
import QtQuick.Layouts
import org.kde.plasma.components as PC
import org.kde.syntaxhighlighting as SH

Column {
    id: body
    required property bool markdown
    required property string message
    required property color ink
    required property font prose
    spacing: 9
    function splitMessage(s) {
        let blocks=[], lines=[], fence="", lang=""
        function flush() {
            let value=lines.join("\n")
            if (fence || value.trim()) blocks.push({code:!!fence, lang:lang, value:fence?value:value.trim()})
            lines=[]
        }
        for (let line of s.replace(/\r\n?/g,"\n").split("\n")) {
            let m=line.match(/^\s*(`{3,}|~{3,})\s*([^\s`]*)\s*$/)
            if (!fence && m) {
                flush()
                fence=m[1]
                lang=m[2].toLowerCase()
            } else if (fence && m && !m[2] && m[1].startsWith(fence)) {
                flush()
                fence=""
                lang=""
            } else lines.push(line)
        }
        flush()
        return blocks
    }
    function language(name) {
        const aliases={"python":"py","python3":"py","javascript":"js","typescript":"ts","bash":"sh","shell":"sh","zsh":"sh","c++":"cpp","c#":"cs","rust":"rs","ruby":"rb","kotlin":"kt","yaml":"yml","golang":"go","html":"html"}
        return SH.Repository.definitionForFileName("snippet."+(aliases[name]||name||"txt"))
    }
    Repeater {
        model:body.splitMessage(body.message)
        delegate:Rectangle {
            id:block
            required property var modelData
            width:body.width
            height:snippet.y+snippet.implicitHeight+(modelData.code?10:0)
            radius:10
            color:modelData.code?"#181825":"transparent"
            RowLayout {
                id:bar
                visible:block.modelData.code
                x:9
                width:parent.width-15
                height:36
                PC.Label {
                    text:block.modelData.lang||"code"
                    textFormat:Text.PlainText
                    color:"#cba6f7"
                    elide:Text.ElideRight
                    Layout.fillWidth:true
                }
                PC.ToolButton {
                    text:feedback.running?"Copied":"Copy"
                    icon.name:feedback.running?"dialog-ok":"edit-copy"
                    onClicked:{
                        snippet.selectAll()
                        snippet.copy()
                        snippet.deselect()
                        feedback.restart()
                    }
                    Timer {id:feedback;interval:1500}
                }
            }
            TextEdit {
                id:snippet
                x:block.modelData.code?10:0
                y:block.modelData.code?bar.height:0
                width:parent.width-2*x
                readOnly:true
                selectByMouse:true
                readonly property bool formatted: body.markdown && !block.modelData.code
                textFormat: formatted ? TextEdit.MarkdownText : TextEdit.PlainText
                onLinkActivated: link => {
                    if (formatted && /^https?:\/\//i.test(link)) Qt.openUrlExternally(link)
                }
                wrapMode:TextEdit.Wrap
                color:block.modelData.code?"#cdd6f4":body.ink
                font:block.modelData.code?Qt.font({family:"monospace",pixelSize:13}):body.prose
                // Keep remote images and embedded HTML out of panel replies.
                text: formatted ? block.modelData.value.replace(/!\[/g,"[").replace(/</g,"&lt;") : block.modelData.value
                palette.link: "#b4befe"
                palette.linkVisited: "#cba6f7"
                selectionColor: "#524976"
                selectedTextColor: "#f1f2ff"
                Loader {
                    active: block.modelData.code
                    sourceComponent: Component {
                        SH.SyntaxHighlighter {
                            textEdit: snippet
                            definition: body.language(block.modelData.lang)
                            theme: SH.Repository.defaultTheme(1)
                        }
                    }
                }
            }
        }
    }
}

import QtQuick
import Qt.labs.platform 1.1
import eHarmful 1.0

// Standalone .ehv generator, styled after the original browser customizer:
// a fixed 320 px colour sidebar on the left and a live editor preview on the
// right.  All edits go through OvSkin.preview(), so the preview and any editor
// using the same .ehv file see the same palette.
Rectangle {
    id: root

    color: "#23262C"

    property var    draft: ({})
    property string draftId: ""
    property bool   dirty: false
    property string pendingKey: ""
    property bool   showThemes: false

    // [key, Chinese name, usage] — the same labels as the HTML customizer.
    readonly property var meta: [
        ["bg",       "画布底色",   "主背景"],
        ["bg2",      "面板底色",   "底栏 / 弹层"],
        ["panel",    "悬停底色",   "悬停与选中"],
        ["line",     "线条",       "边框与分隔"],
        ["ink",      "主文字",     "文字 / 节点"],
        ["dim",      "次级文字",   "表头与标签"],
        ["faint",    "弱文字",     "提示与关闭态"],
        ["sc",       "SIDECHAIN",  "输入侧强调"],
        ["pq",       "POST EQ",    "输出侧强调"],
        ["amber",    "状态色",     "BYP / 警示"],
        ["grid",     "细网格",     "EQ 细网格"],
        ["gridM",    "主网格",     "EQ 主网格"],
        ["settings", "SETTINGS",   "齿轮与悬停环"]
    ]

    function refresh() {
        draft = Object.assign ({}, OvSkin.colors)
        draftId = OvSkin.displayId
        dirty = false
        idField.text = draftId
    }

    function apply() {
        OvSkin.preview (draft, draftId)
    }

    function setColour (key, value) {
        if (! key) return
        let t = String (value).trim ().toUpperCase ()
        if (t.charAt (0) !== "#") t = "#" + t
        if (! /^#[0-9A-F]{6}$/.test (t)) return
        const next = Object.assign ({}, draft)
        next[key] = t
        draft = next
        dirty = true
        apply ()
    }

    function setDisplayId (value) {
        if (draftId === value) return
        draftId = value
        dirty = true
        apply ()
    }

    function choose (key) {
        pendingKey = key
        colorDialog.color = draft[key] || "#000000"
        colorDialog.open ()
    }

    function loadTheme (name) {
        if (OvSkin.loadTheme (name)) {
            refresh ()
            showThemes = false
        }
    }

    function save () {
        if (! OvSkin.saveTheme (nameField.text))
            return
        dirty = false
        refresh ()
    }

    Component.onCompleted: refresh ()

    ColorDialog {
        id: colorDialog
        title: "选择颜色"
        onAccepted: root.setColour (root.pendingKey, colorDialog.color)
    }

    // ---- left sidebar ---------------------------------------------------
    Rectangle {
        id: sidebar
        width: 320
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        color: "#1E2127"
        border.width: 1
        border.color: "#2C3038"

        Column {
            id: sideColumn
            anchors.fill: parent
            anchors.margins: 16
            spacing: 12

            Text {
                text: "eHarmful <b>皮肤定制器</b>"
                textFormat: Text.StyledText
                color: "#E7EBF2"
                font.family: OvTheme.uiFont
                font.pixelSize: 12
                font.letterSpacing: 2.2
                font.bold: true
            }

            Text {
                width: parent.width
                text: "选好颜色和展示 ID，右侧界面即时更新。完成后点 SAVE。"
                wrapMode: Text.WordWrap
                color: "#8B93A3"
                font.family: OvTheme.uiFont
                font.pixelSize: 10
                lineHeight: 1.5
            }

            // display id
            Column {
                width: parent.width
                spacing: 4
                Row {
                    width: parent.width
                    Text {
                        text: "展示 ID"
                        color: "#8B93A3"
                        font.family: OvTheme.uiFont
                        font.pixelSize: 10
                    }
                    Item { width: parent.width - 180; height: 1 }
                    Text {
                        text: draftId.length + " 字节 · UNLIMITED"
                        color: "#6B7484"
                        font.family: OvTheme.uiFont
                        font.pixelSize: 9
                    }
                }
                TextInput {
                    id: idField
                    width: parent.width
                    height: 28
                    color: "#E7EBF2"
                    selectionColor: "#43D9C4"
                    selectedTextColor: "#15181D"
                    font.family: OvTheme.uiFont
                    font.pixelSize: 11
                    verticalAlignment: TextInput.AlignVCenter
                    leftPadding: 8
                    rightPadding: 8
                    onTextChanged: root.setDisplayId (text)
                    Rectangle {
                        anchors.fill: parent
                        z: -1
                        radius: 5
                        color: "#15181D"
                        border.width: 1
                        border.color: idField.activeFocus ? "#43D9C4" : "#2C3038"
                    }
                }
            }

            // colour rows
            Flickable {
                width: parent.width
                height: parent.height - 340
                clip: true
                contentHeight: rowsColumn.height
                boundsBehavior: Flickable.StopAtBounds

                Column {
                    id: rowsColumn
                    width: parent.width
                    spacing: 2

                    Repeater {
                        model: meta
                        delegate: Item {
                            required property var modelData
                            width: rowsColumn.width
                            height: 28

                            Rectangle {
                                id: swatch
                                x: 0
                                anchors.verticalCenter: parent.verticalCenter
                                width: 30
                                height: 22
                                radius: 4
                                color: root.draft[modelData[0]] || "#000000"
                                border.width: 1
                                border.color: "#2C3038"
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.choose (modelData[0])
                                }
                            }

                            Column {
                                x: 40
                                width: parent.width - 122
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 0
                                Text {
                                    width: parent.width
                                    text: modelData[1]
                                    color: "#E7EBF2"
                                    elide: Text.ElideRight
                                    font.family: OvTheme.uiFont
                                    font.pixelSize: 11
                                }
                                Text {
                                    width: parent.width
                                    text: modelData[0] + " · " + modelData[2]
                                    color: "#6B7484"
                                    elide: Text.ElideRight
                                    font.family: OvTheme.uiFont
                                    font.pixelSize: 9
                                }
                            }

                            TextInput {
                                id: hexField
                                width: 74
                                height: 22
                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                text: (root.draft[modelData[0]] || "").toUpperCase ()
                                color: "#8B93A3"
                                selectionColor: "#43D9C4"
                                selectedTextColor: "#15181D"
                                font.family: OvTheme.monoFont
                                font.pixelSize: 10
                                leftPadding: 5
                                rightPadding: 5
                                verticalAlignment: TextInput.AlignVCenter
                                onEditingFinished: root.setColour (modelData[0], text)
                                Rectangle {
                                    anchors.fill: parent
                                    z: -1
                                    radius: 4
                                    color: "#15181D"
                                    border.width: 1
                                    border.color: hexField.activeFocus ? "#43D9C4" : "#2C3038"
                                }
                            }
                        }
                    }
                }
            }

            // actions
            Row {
                width: parent.width
                height: 28
                spacing: 8

                Rectangle {
                    width: 78; height: 28; radius: 5
                    color: "transparent"
                    border.width: 1; border.color: "#2C3038"
                    Text {
                        anchors.centerIn: parent
                        text: "LOAD"
                        color: "#8B93A3"
                        font.family: OvTheme.uiFont
                        font.pixelSize: 10
                    }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.showThemes = true
                    }
                }

                Rectangle {
                    width: 130; height: 28; radius: 5
                    color: "transparent"
                    border.width: 1; border.color: "#2C3038"
                    Text {
                        anchors.centerIn: parent
                        text: "OPEN FOLDER"
                        color: "#8B93A3"
                        font.family: OvTheme.uiFont
                        font.pixelSize: 9
                    }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: OvSkin.openFolder ()
                    }
                }
            }

            // save
            Text {
                text: "SAVE AS"
                color: "#8B93A3"
                font.family: OvTheme.uiFont
                font.pixelSize: 10
                font.letterSpacing: 1
            }

            TextInput {
                id: nameField
                width: parent.width
                height: 28
                text: "My Theme"
                color: "#E7EBF2"
                selectionColor: "#43D9C4"
                selectedTextColor: "#15181D"
                font.family: OvTheme.uiFont
                font.pixelSize: 11
                leftPadding: 8
                rightPadding: 8
                verticalAlignment: TextInput.AlignVCenter
                Rectangle {
                    anchors.fill: parent
                    z: -1
                    radius: 5
                    color: "#15181D"
                    border.width: 1
                    border.color: nameField.activeFocus ? "#43D9C4" : "#2C3038"
                }
            }

            Rectangle {
                width: parent.width
                height: 34
                radius: 6
                color: "#43D9C4"
                Text {
                    anchors.centerIn: parent
                    text: "SAVE"
                    color: "#15181D"
                    font.family: OvTheme.uiFont
                    font.pixelSize: 11
                    font.bold: true
                    font.letterSpacing: 1.2
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.save ()
                }
            }

            Text {
                width: parent.width
                text: OvSkin.status
                color: "#6B7484"
                wrapMode: Text.WordWrap
                font.family: OvTheme.uiFont
                font.pixelSize: 9
            }
        }

        // theme chooser overlay
        Rectangle {
            anchors.fill: parent
            color: "#1E2127"
            visible: root.showThemes
            z: 20

            Column {
                anchors.fill: parent
                anchors.margins: 16
                spacing: 8
                Text {
                    text: "LOAD THEME"
                    color: "#E7EBF2"
                    font.family: OvTheme.uiFont
                    font.pixelSize: 12
                    font.letterSpacing: 2
                }
                Flickable {
                    width: parent.width
                    height: parent.height - 70
                    clip: true
                    contentHeight: themesColumn.height
                    Column {
                        id: themesColumn
                        width: parent.width
                        Repeater {
                            model: OvSkin.themes
                            delegate: Rectangle {
                                required property string modelData
                                width: themesColumn.width
                                height: 28
                                color: "transparent"
                                Text {
                                    anchors.left: parent.left
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: modelData
                                    color: "#E7EBF2"
                                    font.family: OvTheme.uiFont
                                    font.pixelSize: 11
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.loadTheme (modelData)
                                }
                            }
                        }
                    }
                }
                Text {
                    text: "CANCEL"
                    color: "#8B93A3"
                    font.family: OvTheme.uiFont
                    font.pixelSize: 10
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.showThemes = false
                    }
                }
            }
        }
    }

    // ---- right-hand live preview ---------------------------------------
    Rectangle {
        anchors.left: sidebar.right
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        color: "#23262C"
        clip: true

        Item {
            id: design
            width: 1040
            height: 772
            anchors.centerIn: parent
            scale: Math.min ((parent.width - 48) / width, (parent.height - 48) / height)

            Rectangle { anchors.fill: parent; color: OvTheme.bg }

            // header
            Item {
                width: parent.width
                height: 56
                Rectangle {
                    anchors.fill: parent
                    color: OvTheme.bg2
                }
                Text {
                    x: 16
                    anchors.verticalCenter: parent.verticalCenter
                    text: "eHarmful"
                    color: OvTheme.sc
                    font.family: OvTheme.displayFont
                    font.pixelSize: 18
                    font.letterSpacing: 2
                }
                Text {
                    x: 150
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.draftId.length > 0 ? root.draftId : "THEME PREVIEW"
                    color: OvTheme.ink
                    opacity: 0.82
                    font.family: OvTheme.uiFont
                    font.pixelSize: 9
                    font.letterSpacing: 1.1
                }
                Text {
                    anchors.right: parent.right
                    anchors.rightMargin: 16
                    anchors.verticalCenter: parent.verticalCenter
                    text: "SOLO HARM   ±12 dB"
                    color: OvTheme.faint
                    font.family: OvTheme.uiFont
                    font.pixelSize: 9
                    font.letterSpacing: 1
                }
            }

            // two EQ surfaces
            Column {
                anchors.top: parent.top
                anchors.topMargin: 56
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 126
                width: parent.width

                Repeater {
                    model: ["SIDECHAIN EQ", "POST EQ"]
                    delegate: Item {
                        required property string modelData
                        width: parent.width
                        height: parent.height / 2

                        Rectangle {
                            anchors.fill: parent
                            color: OvTheme.bg
                        }

                        Canvas {
                            id: plot
                            anchors.fill: parent
                            onPaint: {
                                const ctx = getContext ("2d")
                                ctx.reset ()
                                const w = width, h = height
                                const accent = modelData === "SIDECHAIN EQ" ? OvTheme.sc : OvTheme.pq
                                // horizontal grid
                                ctx.strokeStyle = OvTheme.grid
                                ctx.lineWidth = 1
                                for (let i = 0; i <= 8; ++i) {
                                    const y = (h / 8) * i
                                    ctx.beginPath (); ctx.moveTo (0, y); ctx.lineTo (w, y); ctx.stroke ()
                                }
                                // vertical grid
                                for (let i = 0; i <= 10; ++i) {
                                    const x = (w / 10) * i
                                    ctx.beginPath (); ctx.moveTo (x, 0); ctx.lineTo (x, h); ctx.stroke ()
                                }
                                // curve
                                ctx.strokeStyle = accent
                                ctx.lineWidth = 1.6
                                ctx.beginPath ()
                                for (let i = 0; i <= 40; ++i) {
                                    const x = w * i / 40
                                    const bump = Math.exp (-Math.pow ((i - 22) / 5.0, 2)) * h * 0.07
                                    const y = h * 0.5 - bump
                                    if (i === 0) ctx.moveTo (x, y); else ctx.lineTo (x, y)
                                }
                                ctx.stroke ()
                            }
                            Connections {
                                target: OvSkin
                                function onSkinChanged() { plot.requestPaint () }
                            }
                        }

                        Text {
                            x: 16
                            y: 8
                            text: modelData
                            color: modelData === "SIDECHAIN EQ" ? OvTheme.sc : OvTheme.pq
                            font.family: OvTheme.uiFont
                            font.pixelSize: 11
                            font.bold: true
                            font.letterSpacing: 2
                        }

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            anchors.top: parent.top
                            anchors.topMargin: 8
                            text: "SAT OS  4x        default        LIM OS  4x"
                            color: OvTheme.faint
                            font.family: OvTheme.uiFont
                            font.pixelSize: 9
                            font.letterSpacing: 1
                        }
                    }
                }
            }

            // deck
            Item {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                height: 126
                Rectangle { anchors.fill: parent; color: OvTheme.bg2 }
                Row {
                    anchors.fill: parent
                    anchors.leftMargin: 24
                    anchors.rightMargin: 24
                    spacing: 44
                    Repeater {
                        model: ["INPUT", "DRIVE", "EVEN/ODD", "HARMONICS",
                                "HARM GAIN", "DE-EMPH", "AIR PROTECT", "OUTPUT"]
                        delegate: Item {
                            required property string modelData
                            width: 76
                            height: parent.height
                            Rectangle {
                                width: 42; height: 42; radius: 21
                                anchors.horizontalCenter: parent.horizontalCenter
                                anchors.top: parent.top
                                anchors.topMargin: 20
                                color: "transparent"
                                border.width: 2
                                border.color: modelData === "EVEN/ODD"
                                              ? OvTheme.amber
                                              : (modelData === "HARMONICS" ? OvTheme.sc : OvTheme.pq)
                            }
                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                anchors.top: parent.top
                                anchors.topMargin: 76
                                text: modelData
                                color: OvTheme.faint
                                font.family: OvTheme.uiFont
                                font.pixelSize: 9
                                font.letterSpacing: 0.5
                            }
                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                anchors.top: parent.top
                                anchors.topMargin: 90
                                text: "0.00"
                                color: OvTheme.ink
                                font.family: OvTheme.uiFont
                                font.pixelSize: 10
                            }
                        }
                    }
                }
            }
        }
    }
}

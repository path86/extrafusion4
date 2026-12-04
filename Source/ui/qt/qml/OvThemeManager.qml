import QtQuick
import eHarmful 1.0

// eHarmful — Theme Manager.
//
// The Qt/QML replacement for the old HTML skin customizer.  It edits the same
// 13 base colours + display id, previews them on the live editor, and writes
// .ehv (eHarmful Visual) files into OvSkin's theme folder.  It is deliberately
// not in any menu: open it with the secret shortcut in main.qml.
Item {
    id: root

    objectName: "themeManager"
    anchors.fill: parent
    visible: false
    z: 12000

    signal closed()

    property var draft: ({})
    property string draftId: ""
    property int rev: 0
    property bool dirty: false
    property string selectedTheme: ""
    property string pickerKey: ""
    property real pickH: 0
    property real pickS: 1
    property real pickV: 1

    readonly property var keys: [
        { key: "bg",       label: "CANVAS" },
        { key: "bg2",      label: "PANEL" },
        { key: "panel",    label: "HOVER" },
        { key: "line",     label: "LINES" },
        { key: "ink",      label: "TEXT" },
        { key: "dim",      label: "DIM" },
        { key: "faint",    label: "FAINT" },
        { key: "sc",       label: "SIDECHAIN" },
        { key: "pq",       label: "POST EQ" },
        { key: "amber",    label: "AMBER" },
        { key: "grid",     label: "GRID" },
        { key: "gridM",    label: "GRID MAJOR" },
        { key: "settings", label: "SETTINGS" }
    ]

    // ---- open / close ---------------------------------------------------
    function open() {
        draft = Object.assign ({}, OvSkin.colors)
        draftId = OvSkin.displayId
        rev++
        dirty = false
        pickerKey = ""
        selectedTheme = OvSkin.sourceName
        nameField.text = (selectedTheme.length === 0 || isBuiltin (selectedTheme))
                         ? "My Theme" : themeBase (selectedTheme)
        visible = true
        forceActiveFocus()
    }

    function close() {
        // Closing without SAVE discards the live preview.
        if (dirty)
            OvSkin.revert()
        visible = false
        pickerKey = ""
        root.closed()
    }

    function toggle() {
        if (visible) close()
        else open()
    }

    function themeBase (name) {
        return name.replace (/\.[^.]+$/, "")
    }

    function refreshDraft() {
        draft = Object.assign ({}, OvSkin.colors)
        draftId = OvSkin.displayId
        rev++
        dirty = false
        selectedTheme = OvSkin.sourceName
        nameField.text = (selectedTheme.length === 0 || isBuiltin (selectedTheme))
                         ? "My Theme" : themeBase (selectedTheme)
    }

    function isBuiltin (name) {
        return name === "Vladimir" || name === "Overteonlike"
    }

    function apply() {
        OvSkin.preview (draft, draftId)
    }

    // ---- draft editing --------------------------------------------------
    function setColour (key, value) {
        let t = String (value).trim ().toUpperCase ()
        if (t.charAt (0) !== "#")
            t = "#" + t
        if (! /^#[0-9A-F]{6}$/.test (t)) {
            rev++
            return false
        }
        if (draft[key] === t)
            return true
        const next = Object.assign ({}, draft)
        next[key] = t
        draft = next
        rev++
        dirty = true
        if (pickerKey === key) {
            const hsv = hexToHsv (t)
            pickH = hsv.h
            pickS = hsv.s
            pickV = hsv.v
        }
        apply ()
        return true
    }

    function setDisplayId (value) {
        if (draftId === value)
            return
        draftId = value
        dirty = true
        apply ()
    }

    // ---- theme list -----------------------------------------------------
    function loadSelected() {
        if (! selectedTheme)
            return
        if (OvSkin.loadTheme (selectedTheme))
            refreshDraft ()
    }

    function saveCurrent() {
        if (! OvSkin.saveTheme (nameField.text))
            return
        dirty = false
        selectedTheme = themeBase (OvSkin.sourceName)
        nameField.text = selectedTheme
    }

    function exportLegacy() {
        OvSkin.saveLegacyTheme (nameField.text)
    }

    function deleteSelected() {
        if (! selectedTheme)
            return
        if (! OvSkin.deleteTheme (selectedTheme))
            return
        selectedTheme = ""
        refreshDraft ()
    }

    function resetAll() {
        draft = OvSkin.defaultColours ()
        draftId = ""
        rev++
        dirty = true
        apply ()
    }

    function revertAll() {
        OvSkin.revert ()
        refreshDraft ()
    }

    // ---- colour picker --------------------------------------------------
    function openPicker (key) {
        pickerKey = key
        const hsv = hexToHsv (draft[key] || "#000000")
        pickH = hsv.h
        pickS = hsv.s
        pickV = hsv.v
        rev++
    }

    function pickSV (x, y) {
        pickS = Math.max (0, Math.min (1, x / svCanvas.width))
        pickV = 1 - Math.max (0, Math.min (1, y / svCanvas.height))
        applyPicker ()
    }

    function pickHue (x) {
        pickH = Math.max (0, Math.min (1, x / hueCanvas.width))
        applyPicker ()
    }

    function applyPicker() {
        if (! pickerKey)
            return
        const c = Qt.hsva (pickH, pickS, pickV, 1)
        const hex = rgbToHex (c.r, c.g, c.b)
        setColour (pickerKey, hex)
        svCanvas.requestPaint ()
        hueCanvas.requestPaint ()
    }

    function rgbToHex (r, g, b) {
        const h = v => Math.round (v * 255).toString (16).padStart (2, "0")
        return ("#" + h (r) + h (g) + h (b)).toUpperCase ()
    }

    function hexToHsv (hex) {
        const r = parseInt (hex.slice (1, 3), 16) / 255
        const g = parseInt (hex.slice (3, 5), 16) / 255
        const b = parseInt (hex.slice (5, 7), 16) / 255
        const max = Math.max (r, g, b), min = Math.min (r, g, b)
        const d = max - min
        let h = 0
        if (d > 1e-9) {
            if (max === r)      h = ((g - b) / d) % 6
            else if (max === g) h = (b - r) / d + 2
            else                h = (r - g) / d + 4
            h /= 6
            if (h < 0) h += 1
        }
        return { h: h, s: max > 1e-9 ? d / max : 0, v: max }
    }

    // ---- components -----------------------------------------------------
    component Chip: Rectangle {
        id: chip
        property string label: ""
        signal clicked()
        width: chipText.implicitWidth + 20
        height: 22
        radius: 5
        color: chipMouse.containsMouse ? OvTheme.panel : "transparent"
        border.width: 1
        border.color: chipMouse.containsMouse ? OvTheme.ink : OvTheme.line
        Text {
            id: chipText
            anchors.centerIn: parent
            text: chip.label
            color: OvTheme.ink
            font.family: OvTheme.uiFont
            font.pixelSize: 9
            font.letterSpacing: 0.8
        }
        MouseArea {
            id: chipMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: chip.clicked()
        }
    }

    component ColourRow: Row {
        id: row
        property string ckey: ""
        property string clabel: ""
        spacing: 6
        width: 250
        height: 24

        Text {
            width: 74
            anchors.verticalCenter: parent.verticalCenter
            text: row.clabel
            color: OvTheme.dim
            elide: Text.ElideRight
            font.family: OvTheme.uiFont
            font.pixelSize: 9
            font.letterSpacing: 0.5
        }
        Rectangle {
            width: 28
            height: 20
            anchors.verticalCenter: parent.verticalCenter
            radius: 3
            color: root.draft[row.ckey] || "#000000"
            border.width: 1
            border.color: root.pickerKey === row.ckey ? OvTheme.ink : OvTheme.line
            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: root.openPicker (row.ckey)
            }
        }
        Rectangle {
            width: 94
            height: 20
            anchors.verticalCenter: parent.verticalCenter
            radius: 3
            color: OvTheme.bg
            border.width: 1
            border.color: hexInput.activeFocus ? OvTheme.ink : OvTheme.line
            TextInput {
                id: hexInput
                anchors.fill: parent
                anchors.leftMargin: 5
                verticalAlignment: TextInput.AlignVCenter
                color: OvTheme.ink
                selectionColor: OvTheme.sc
                selectedTextColor: OvTheme.bg
                font.family: OvTheme.uiFont
                font.pixelSize: 9
                clip: true
                selectByMouse: true
                text: root.draft[row.ckey] || ""
                onEditingFinished: {
                    root.setColour (row.ckey, text)
                    text = root.draft[row.ckey]
                }
                Connections {
                    target: root
                    function onRevChanged() {
                        if (! hexInput.activeFocus)
                            hexInput.text = root.draft[row.ckey] || ""
                    }
                }
            }
        }
    }

    // ---- dim layer ------------------------------------------------------
    Rectangle {
        anchors.fill: parent
        color: OvTheme.alpha (OvTheme.bg, 0.88)
        MouseArea {
            anchors.fill: parent
            onClicked: root.close()
        }
    }

    // ---- card -----------------------------------------------------------
    Rectangle {
        id: card
        width: 900
        height: 680
        anchors.centerIn: parent
        radius: 12
        color: OvTheme.bg2
        border.width: 1
        border.color: OvTheme.line
        MouseArea { anchors.fill: parent }

        Column {
            id: content
            anchors.fill: parent
            anchors.margins: 22
            spacing: 10

            // header
            Row {
                width: parent.width
                spacing: 10
                Text {
                    text: "THEME"
                    color: OvTheme.ink
                    font.family: OvTheme.displayFont
                    font.pixelSize: 18
                    font.letterSpacing: 3
                }
                Text {
                    text: "MANAGER"
                    color: OvTheme.sc
                    font.family: OvTheme.displayFont
                    font.pixelSize: 18
                    font.letterSpacing: 3
                }
                Item { width: parent.width - 330; height: 1 }
                Text {
                    text: ".evp"
                    color: OvTheme.faint
                    font.family: OvTheme.uiFont
                    font.pixelSize: 9
                    anchors.verticalCenter: parent.verticalCenter
                }
                Text {
                    text: "CLOSE"
                    color: closeMa.containsMouse ? OvTheme.ink : OvTheme.dim
                    font.family: OvTheme.uiFont
                    font.pixelSize: 10
                    font.letterSpacing: 1.5
                    anchors.verticalCenter: parent.verticalCenter
                    MouseArea {
                        id: closeMa
                        anchors.fill: parent
                        anchors.margins: -6
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.close()
                    }
                }
            }

            Rectangle { width: parent.width; height: 1; color: OvTheme.line }

            Row {
                width: parent.width
                height: parent.height - 62
                spacing: 18

                // ---- theme list -----------------------------------------
                Column {
                    width: 230
                    height: parent.height
                    spacing: 8

                    Text {
                        text: "THEMES"
                        color: OvTheme.dim
                        font.family: OvTheme.uiFont
                        font.pixelSize: 10
                        font.letterSpacing: 1.4
                    }

                    ListView {
                        id: themeList
                        width: parent.width
                        height: 235
                        clip: true
                        model: OvSkin.themes
                        spacing: 1
                        delegate: Rectangle {
                            required property string modelData
                            width: themeList.width
                            height: 24
                            radius: 3
                            color: root.selectedTheme === modelData ? OvTheme.panel : "transparent"
                            Text {
                                anchors.left: parent.left
                                anchors.leftMargin: 6
                                anchors.verticalCenter: parent.verticalCenter
                                width: parent.width - 12
                                text: modelData
                                color: root.selectedTheme === modelData ? OvTheme.ink : OvTheme.dim
                                elide: Text.ElideRight
                                font.family: OvTheme.uiFont
                                font.pixelSize: 10
                            }
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    root.selectedTheme = modelData
                                    nameField.text = modelData
                                }
                                onDoubleClicked: root.loadSelected ()
                            }
                        }
                    }

                    Row {
                        spacing: 6
                        Chip { label: "LOAD"; onClicked: root.loadSelected () }
                        Chip { label: "DELETE"; onClicked: root.deleteSelected () }
                    }
                    Chip { label: "OPEN FOLDER"; onClicked: OvSkin.openFolder () }

                    Rectangle { width: parent.width; height: 1; color: OvTheme.line }

                    Text {
                        text: "SAVE AS"
                        color: OvTheme.dim
                        font.family: OvTheme.uiFont
                        font.pixelSize: 10
                        font.letterSpacing: 1.4
                    }
                    Rectangle {
                        width: parent.width
                        height: 24
                        radius: 4
                        color: OvTheme.bg
                        border.width: 1
                        border.color: nameField.activeFocus ? OvTheme.ink : OvTheme.line
                        TextInput {
                            id: nameField
                            anchors.fill: parent
                            anchors.leftMargin: 6
                            anchors.rightMargin: 6
                            verticalAlignment: TextInput.AlignVCenter
                            color: OvTheme.ink
                            selectionColor: OvTheme.sc
                            selectedTextColor: OvTheme.bg
                            font.family: OvTheme.uiFont
                            font.pixelSize: 10
                            selectByMouse: true
                            clip: true
                        }
                    }
                    Row {
                        spacing: 6
                        Chip { label: "SAVE"; onClicked: root.saveCurrent () }
                        Chip { label: "REVERT"; onClicked: root.revertAll () }
                        Chip { label: "RESET"; onClicked: root.resetAll () }
                    }
                    Row {
                        spacing: 6
                        Chip { label: "EVP → EHV"; onClicked: root.exportLegacy () }
                    }

                    Text {
                        width: parent.width
                        text: OvSkin.status
                        color: OvTheme.faint
                        wrapMode: Text.WordWrap
                        font.family: OvTheme.uiFont
                        font.pixelSize: 9
                    }
                }

                Rectangle { width: 1; height: parent.height; color: OvTheme.line }

                // ---- colours -------------------------------------------
                Column {
                    width: parent.width - 270
                    height: parent.height
                    spacing: 8

                    Text {
                        text: "COLOURS · " + (root.dirty ? "UNSAVED" : "LIVE")
                        color: root.dirty ? OvTheme.amber : OvTheme.dim
                        font.family: OvTheme.uiFont
                        font.pixelSize: 10
                        font.letterSpacing: 1.4
                    }

                    Grid {
                        width: parent.width
                        columns: 2
                        columnSpacing: 16
                        rowSpacing: 3
                        Repeater {
                            model: root.keys
                            ColourRow {
                                ckey: modelData.key
                                clabel: modelData.label
                            }
                        }
                    }

                    Row {
                        width: parent.width
                        spacing: 8
                        Text {
                            width: 74
                            anchors.verticalCenter: parent.verticalCenter
                            text: "DISPLAY ID"
                            color: OvTheme.dim
                            font.family: OvTheme.uiFont
                            font.pixelSize: 9
                            font.letterSpacing: 0.5
                        }
                        Rectangle {
                            width: parent.width - 86
                            height: 22
                            radius: 3
                            color: OvTheme.bg
                            border.width: 1
                            border.color: idInput.activeFocus ? OvTheme.ink : OvTheme.line
                            TextInput {
                                id: idInput
                                anchors.fill: parent
                                anchors.leftMargin: 6
                                anchors.rightMargin: 6
                                verticalAlignment: TextInput.AlignVCenter
                                color: OvTheme.ink
                                selectionColor: OvTheme.sc
                                selectedTextColor: OvTheme.bg
                                font.family: OvTheme.uiFont
                                font.pixelSize: 10
                                selectByMouse: true
                                clip: true
                                text: root.draftId
                                onEditingFinished: root.setDisplayId (text)
                            }
                        }
                    }

                    // ---- picker ---------------------------------------
                    Rectangle {
                        width: parent.width
                        height: root.pickerKey ? 168 : 0
                        visible: height > 0
                        radius: 5
                        color: OvTheme.bg
                        border.width: 1
                        border.color: OvTheme.line

                        Row {
                            anchors.fill: parent
                            anchors.margins: 8
                            spacing: 12

                            Column {
                                spacing: 5
                                Canvas {
                                    id: svCanvas
                                    width: 320
                                    height: 118
                                    onPaint: {
                                        const ctx = getContext ("2d")
                                        ctx.reset ()
                                        const w = width, h = height
                                        ctx.fillStyle = Qt.hsva (root.pickH, 1, 1, 1)
                                        ctx.fillRect (0, 0, w, h)
                                        let g = ctx.createLinearGradient (0, 0, w, 0)
                                        g.addColorStop (0, "rgba(255,255,255,1)")
                                        g.addColorStop (1, "rgba(255,255,255,0)")
                                        ctx.fillStyle = g
                                        ctx.fillRect (0, 0, w, h)
                                        g = ctx.createLinearGradient (0, 0, 0, h)
                                        g.addColorStop (0, "rgba(0,0,0,0)")
                                        g.addColorStop (1, "rgba(0,0,0,1)")
                                        ctx.fillStyle = g
                                        ctx.fillRect (0, 0, w, h)
                                        ctx.beginPath ()
                                        ctx.arc (root.pickS * w, (1 - root.pickV) * h, 4, 0, Math.PI * 2)
                                        ctx.lineWidth = 1.5
                                        ctx.strokeStyle = "#ffffff"
                                        ctx.stroke ()
                                        ctx.beginPath ()
                                        ctx.arc (root.pickS * w, (1 - root.pickV) * h, 5.5, 0, Math.PI * 2)
                                        ctx.strokeStyle = "rgba(0,0,0,0.65)"
                                        ctx.stroke ()
                                    }
                                    MouseArea {
                                        anchors.fill: parent
                                        onPressed: root.pickSV (mouse.x, mouse.y)
                                        onPositionChanged: if (pressed) root.pickSV (mouse.x, mouse.y)
                                    }
                                    Connections {
                                        target: root
                                        function onRevChanged() { svCanvas.requestPaint () }
                                    }
                                }
                                Canvas {
                                    id: hueCanvas
                                    width: 320
                                    height: 14
                                    onPaint: {
                                        const ctx = getContext ("2d")
                                        ctx.reset ()
                                        const g = ctx.createLinearGradient (0, 0, width, 0)
                                        for (let i = 0; i <= 6; ++i)
                                            g.addColorStop (i / 6, Qt.hsva (i / 6, 1, 1, 1))
                                        ctx.fillStyle = g
                                        ctx.fillRect (0, 0, width, height)
                                        ctx.fillStyle = "#ffffff"
                                        ctx.fillRect (Math.max (0, Math.min (1, root.pickH)) * width - 1, 0, 2, height)
                                    }
                                    MouseArea {
                                        anchors.fill: parent
                                        onPressed: root.pickHue (mouse.x)
                                        onPositionChanged: if (pressed) root.pickHue (mouse.x)
                                    }
                                    Connections {
                                        target: root
                                        function onRevChanged() { hueCanvas.requestPaint () }
                                    }
                                }
                            }

                            Column {
                                width: 180
                                spacing: 6
                                Text {
                                    text: root.pickerKey.toUpperCase ()
                                    color: OvTheme.dim
                                    font.family: OvTheme.uiFont
                                    font.pixelSize: 9
                                    font.letterSpacing: 1
                                }
                                Rectangle {
                                    width: 120
                                    height: 54
                                    radius: 4
                                    color: root.draft[root.pickerKey] || "#000000"
                                    border.width: 1
                                    border.color: OvTheme.line
                                }
                                Text {
                                    text: root.draft[root.pickerKey] || ""
                                    color: OvTheme.ink
                                    font.family: OvTheme.uiFont
                                    font.pixelSize: 11
                                    font.letterSpacing: 1
                                }
                                Text {
                                    text: "Click a swatch above.\nHue / saturation / value\nare applied live."
                                    color: OvTheme.faint
                                    font.family: OvTheme.uiFont
                                    font.pixelSize: 9
                                    lineHeight: 1.5
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    Keys.onEscapePressed: root.close ()
}

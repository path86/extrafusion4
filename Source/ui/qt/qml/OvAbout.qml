import QtQuick

// #about — a full About PAGE, not a dialog.
//
// The V.A artwork is the page background, the credits scroll themselves, and
// the only close affordance is the V.A-style sector in the top-left corner.
// The scroll pauses at the end, then eases back to the top instead of snapping:
// the page still auto-scrolls, but it never jumps under the reader.
Item {
    id: root

    property var engine: null
    signal closed()

    anchors.fill: parent
    visible: false

    // ---- page background -------------------------------------------------
    Image {
        anchors.fill: parent
        source: "qrc:/res/vla_logo.png"
        fillMode: Image.PreserveAspectCrop
        smooth: true
        mipmap: true
        opacity: 0.38
    }

    // A vertical wash keeps the credits legible over the bright artwork.
    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0.00; color: OvTheme.alpha (OvTheme.bg, 0.88) }
            GradientStop { position: 0.45; color: OvTheme.alpha (OvTheme.bg, 0.62) }
            GradientStop { position: 1.00; color: OvTheme.alpha (OvTheme.bg, 0.94) }
        }
        MouseArea {
            anchors.fill: parent
            onClicked: root.close()
        }
    }

    // ---- scrolling credits page -----------------------------------------
    Item {
        id: page
        width: 460
        height: Math.min (parent.height - 80, 430)
        anchors.centerIn: parent

        MouseArea { anchors.fill: parent }          // swallow clicks

        Flickable {
            id: credits
            anchors.fill: parent
            clip: true
            contentWidth: width
            contentHeight: creditColumn.implicitHeight + 30
            boundsBehavior: Flickable.StopAtBounds
            flickableDirection: Flickable.VerticalFlick

            onMovementStarted: {
                scrollHold.stop ()
                rewind.stop ()
                rewinding = false
            }

            Column {
                id: creditColumn
                width: credits.width
                spacing: 12
                topPadding: 6

                Text {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    text: "eHarmful"
                    color: OvTheme.ink
                    font.family: OvTheme.displayFont
                    font.pixelSize: 30
                    font.letterSpacing: 4
                }

                Text {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    text: ovVersion + "  ·  VLADIMIR AUDIO (formerly XYAS)"
                    color: OvTheme.faint
                    font.family: OvTheme.uiFont
                    font.pixelSize: 10
                    font.letterSpacing: 1.4
                }

                Text {
                    width: parent.width
                    topPadding: 10
                    wrapMode: Text.WordWrap
                    color: OvTheme.dim
                    font.family: OvTheme.uiFont
                    font.pixelSize: 11
                    lineHeight: 1.7
                    textFormat: Text.StyledText
                    text: "eHarmful is a harmonic-injection equaliser: the sidechain EQ shapes what the saturator hears, only the newly generated harmonics are extracted, and the dry signal keeps its own transients while the Post EQ tunes the combined result."
                }

                Rectangle {
                    width: parent.width
                    height: 1
                    color: OvTheme.line
                }

                Text {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    text: "CREDITS"
                    color: OvTheme.pq
                    font.family: OvTheme.uiFont
                    font.pixelSize: 9
                    font.letterSpacing: 2.2
                }

                Repeater {
                    model: [
                        ["Vladimir Audio (PATH86)", "product, branding, host integration"],
                        ["eonun", "original Overteon design and core DSP algorithms"],
                        ["Eur9ka · Xyas", "original Overteon development"],
                        ["JUCE 8", "audio plug-in framework (AGPL-3.0 / commercial)"],
                        ["Qt 6", "QML editor runtime (GPL-3.0)"],
                        ["Inter · EDIX (Dumpatom)", "typefaces"],
                        ["torarnv/jucexqt · The Qt Company", "Qt-in-host window embedding (BSD-3-Clause)"]
                    ]

                    Column {
                        width: creditColumn.width
                        spacing: 1
                        Text {
                            width: parent.width
                            horizontalAlignment: Text.AlignHCenter
                            text: modelData[0]
                            color: OvTheme.ink
                            font.family: OvTheme.uiFont
                            font.pixelSize: 10
                        }
                        Text {
                            width: parent.width
                            horizontalAlignment: Text.AlignHCenter
                            text: modelData[1]
                            color: OvTheme.faint
                            font.family: OvTheme.uiFont
                            font.pixelSize: 9
                        }
                    }
                }

                Rectangle {
                    width: parent.width
                    height: 1
                    color: OvTheme.line
                }

                // The original-project credit stays, in deliberately small type.
                Text {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                    color: OvTheme.faint
                    font.family: OvTheme.uiFont
                    font.pixelSize: 8
                    lineHeight: 1.5
                    textFormat: Text.StyledText
                    text: "Formerly developed by <b>eonun</b> as Overteon — thanks for the core DSP algorithms!"
                }

                Text {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    text: "Licensed under the GNU AGPL v3.0 · see LICENSE and NOTICE"
                    color: OvTheme.faint
                    font.family: OvTheme.uiFont
                    font.pixelSize: 9
                }

                Text {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    text: "github.com/path86/extrafusion4"
                    color: linkMa.containsMouse ? OvTheme.pq : OvTheme.dim
                    font.family: OvTheme.uiFont
                    font.pixelSize: 9
                    font.letterSpacing: 0.6

                    MouseArea {
                        id: linkMa
                        anchors.fill: parent
                        anchors.margins: -4
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Qt.openUrlExternally ("https://github.com/path86/extrafusion4")
                    }
                }
            }
        }
    }

    // ---- top-left V.A sector close ---------------------------------------
    //
    // The V.A logo is a cyan quarter-disc with concentric bulges.  This is the
    // actual close affordance: a sector in the top-left corner, in the logo
    // cyan, with rings that expand out of the corner while the page is open.
    Item {
        id: closeSector
        x: 0
        y: 0
        width: 124
        height: 124
        z: 20

        property real phase: 0
        property bool hovered: false

        NumberAnimation on phase {
            from: 0
            to: 1
            duration: 2200
            loops: Animation.Infinite
            running: root.visible
        }

        Canvas {
            id: sectorCanvas
            anchors.fill: parent
            onPaint: {
                const ctx = getContext ("2d")
                ctx.reset ()
                const R = Math.min (width, height)

                // expanding bulges, same cyan as the V.A wordmark
                for (let i = 0; i < 3; ++i) {
                    const t = (closeSector.phase + i / 3) % 1
                    const rad = R * (0.34 + 0.64 * t)
                    ctx.globalAlpha = 0.13 * (1 - t)
                    ctx.beginPath ()
                    ctx.moveTo (0, 0)
                    ctx.arc (0, 0, rad, 0, Math.PI / 2)
                    ctx.closePath ()
                    ctx.fillStyle = "#7FD8CF"
                    ctx.fill ()
                }

                const rad = R * 0.74
                const g = ctx.createRadialGradient (0, 0, 0, 0, 0, rad)
                g.addColorStop (0.00, "#0B2725")
                g.addColorStop (0.55, "#2E7771")
                g.addColorStop (1.00, "#7FD8CF")
                ctx.globalAlpha = closeSector.hovered ? 0.92 : 0.74
                ctx.fillStyle = g
                ctx.beginPath ()
                ctx.moveTo (0, 0)
                ctx.arc (0, 0, rad, 0, Math.PI / 2)
                ctx.closePath ()
                ctx.fill ()

                ctx.globalAlpha = 0.85
                ctx.strokeStyle = "#B9E6E1"
                ctx.lineWidth = 1.2
                ctx.stroke ()
            }
            Connections {
                target: closeSector
                function onPhaseChanged() { sectorCanvas.requestPaint () }
                function onHoveredChanged() { sectorCanvas.requestPaint () }
            }
        }

        Text {
            x: 18
            y: 20
            text: "CLOSE"
            color: "#DCE6E9"
            font.family: OvTheme.uiFont
            font.pixelSize: 9
            font.letterSpacing: 1.6
        }

        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onEntered: closeSector.hovered = true
            onExited: closeSector.hovered = false
            onClicked: root.close ()
        }
    }

    // ---- page auto-scroll ------------------------------------------------
    //
    // 40 ms ticks, about 14 px/s.  At the bottom the page holds for a moment
    // and then eases back to the top, rather than the old instant snap.
    property bool rewinding: false

    Timer {
        id: scrollTimer
        interval: 40
        repeat: true
        running: root.visible && !credits.moving && !credits.flicking
        onTriggered: {
            if (rewinding || credits.moving || credits.flicking)
                return
            const max = Math.max (0, credits.contentHeight - credits.height)
            if (max < 4)
                return
            if (credits.contentY >= max - 0.5) {
                scrollHold.start ()
                return
            }
            credits.contentY = Math.min (max, credits.contentY + 0.55)
        }
    }

    Timer {
        id: scrollHold
        interval: 1600
        repeat: false
        onTriggered: {
            if (! root.visible)
                return
            rewinding = true
            rewind.from = credits.contentY
            rewind.to = 0
            rewind.start ()
        }
    }

    NumberAnimation {
        id: rewind
        target: credits
        property: "contentY"
        duration: 1400
        easing.type: Easing.InOutQuad
        onStopped: rewinding = false
    }

    function open() {
        visible = true
        scrollHold.stop ()
        rewind.stop ()
        rewinding = false
        credits.contentY = 0
        forceActiveFocus ()
    }

    function close() {
        scrollHold.stop ()
        rewind.stop ()
        rewinding = false
        visible = false
        root.closed ()
    }

    Keys.onEscapePressed: root.close ()
}

import QtQuick

// #about — eHarmful credits.
//
// The old version put the whole credits column in a self-scrolling Flickable:
// the loop jumped back to the top while it was being read, and the only CLOSE
// was the last line *inside* that scroller, so it moved with the text.  Now
// the header (and CLOSE) are fixed, and scrolling is manual only.
//
// The backdrop is a translucent theme scrim rather than a full-screen logo, so
// the frosted surfaces underneath stay visible and there is no opaque image to
// alias or flash on a GPU that cannot sample it.
Item {
    id: root

    property var engine: null
    signal closed()

    anchors.fill: parent
    visible: false

    // ---- backdrop -------------------------------------------------------
    // The V.A artwork stays as the About background.  It is deliberately dim
    // under the theme wash: the page reads as a dark, cool surface, not as the
    // bright cyan logo itself (the top-left sector carries that accent).
    Image {
        anchors.fill: parent
        source: "qrc:/res/vla_logo.png"
        fillMode: Image.PreserveAspectCrop
        smooth: true
        mipmap: true
        opacity: 0.26
    }

    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0.00; color: OvTheme.alpha (OvTheme.bg, 0.84) }
            GradientStop { position: 0.45; color: OvTheme.alpha (OvTheme.bg, 0.70) }
            GradientStop { position: 1.00; color: OvTheme.alpha (OvTheme.bg, 0.92) }
        }
        MouseArea {
            anchors.fill: parent
            onClicked: root.close()
        }
    }

    // ---- card -----------------------------------------------------------
    Rectangle {
        id: card
        width: 540
        height: Math.min (parent.height - 80, 600)
        anchors.centerIn: parent
        radius: 12
        color: OvTheme.bg2
        border.width: 1
        border.color: OvTheme.line

        MouseArea { anchors.fill: parent }          // swallow clicks

        Column {
            anchors.fill: parent
            anchors.margins: 22
            spacing: 10

            // fixed header: close never scrolls out of reach
            Item {
                width: parent.width
                height: 24

                Row {
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 10
                    Text {
                        text: "ABOUT"
                        color: OvTheme.ink
                        font.family: OvTheme.displayFont
                        font.pixelSize: 18
                        font.letterSpacing: 3
                    }
                    Text {
                        text: "eHarmful"
                        color: OvTheme.pq
                        font.family: OvTheme.displayFont
                        font.pixelSize: 18
                        font.letterSpacing: 3
                    }
                }
            }

            Rectangle { width: parent.width; height: 1; color: OvTheme.line }

            Flickable {
                id: credits
                width: parent.width
                height: parent.height - 56
                clip: true
                contentWidth: width
                contentHeight: creditColumn.implicitHeight + 10
                boundsBehavior: Flickable.StopAtBounds
                flickableDirection: Flickable.VerticalFlick

                Column {
                    id: creditColumn
                    width: credits.width
                    spacing: 12
                    topPadding: 4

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
    }

    // ---- top-left sector close -----------------------------------------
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

    function open()  { visible = true; credits.contentY = 0; forceActiveFocus() }
    function close() { visible = false; root.closed() }

    Keys.onEscapePressed: root.close()
}

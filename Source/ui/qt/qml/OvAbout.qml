import QtQuick

// #about: Vladimir Audio branding over the Vla.png background, with a
// scrolling credits panel.  The original project credit stays, deliberately in
// small type: this plug-in began life as Overteon by eonun.
Item {
    id: root

    property var engine: null
    signal closed()

    anchors.fill: parent
    visible: false

    // ---- backdrop ---------------------------------------------------------
    Rectangle {
        anchors.fill: parent
        color: Qt.rgba (8 / 255, 9 / 255, 12 / 255, 0.62)
        MouseArea {
            anchors.fill: parent
            onClicked: root.close()
        }
    }

    Image {
        source: "qrc:/res/vla_logo.png"
        anchors.fill: parent
        fillMode: Image.PreserveAspectCrop
        opacity: 0.42
        smooth: true
        mipmap: true
    }

    // A vertical wash keeps the credits legible over the bright artwork.
    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0.0; color: "#d90b0d10" }
            GradientStop { position: 0.45; color: "#a60b0d10" }
            GradientStop { position: 1.0; color: "#ee0b0d10" }
        }
    }

    // ---- credits panel ----------------------------------------------------
    Item {
        id: panel
        width: 460
        height: Math.min (parent.height - 80, 560)
        anchors.centerIn: parent

        MouseArea { anchors.fill: parent }          // swallow clicks

        Flickable {
            id: credits
            anchors.fill: parent
            clip: true
            contentWidth: width
            contentHeight: creditColumn.implicitHeight + 30
            boundsBehavior: Flickable.StopAtBounds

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

                Text {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    topPadding: 8
                    text: "CLOSE"
                    color: closeMa.containsMouse ? OvTheme.ink : OvTheme.dim
                    font.family: OvTheme.uiFont
                    font.pixelSize: 10
                    font.letterSpacing: 1.5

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
        }

        // Slow, looping credit scroll; any manual drag pauses it for a moment.
        Timer {
            interval: 40
            repeat: true
            running: root.visible
            onTriggered: {
                if (credits.moving || credits.flicking)
                    return
                var max = Math.max (0, credits.contentHeight - credits.height)
                credits.contentY = (credits.contentY >= max) ? 0 : credits.contentY + 0.55
            }
        }
    }

    function open()  { visible = true; credits.contentY = 0 }
    function close() { visible = false; root.closed() }

    Keys.onEscapePressed: root.close()
}

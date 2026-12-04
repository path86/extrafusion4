pragma Singleton
import QtQuick

// Colour + metric tokens.
//
// The colours are not constants any more: `OvSkin` (the context property set
// by OvQmlEditor / the preview) loads a customizer JSON or HTML file and
// exposes the 13 stored + 9 derived colours.  These bindings are what makes a
// skin change repaint every QML item; the C++ painters receive the same values
// through their own Q_PROPERTYs (OvEqView.plotBg / gridMinor, OvMeterView.*).
//
// The defaults live in OvSkin.cpp and match SKIN_DEFAULTS in the customizer.
QtObject {
    readonly property color bg:      OvSkin.bg
    readonly property color bg2:     OvSkin.bg2
    readonly property color panel:   OvSkin.panel
    readonly property color line:    OvSkin.line
    readonly property color ink:     OvSkin.ink
    readonly property color dim:     OvSkin.dim
    readonly property color faint:   OvSkin.faint

    readonly property color sc:      OvSkin.sc      // sidechain accent
    readonly property color pq:      OvSkin.pq      // post-eq accent
    readonly property color amber:   OvSkin.amber
    readonly property color settings: OvSkin.settings
    readonly property color grid:    OvSkin.grid
    readonly property color gridM:   OvSkin.gridM
    readonly property color gridMinor: OvSkin.gridMinor
    readonly property color gridMajor: OvSkin.gridMajor
    readonly property color gridZero:  OvSkin.gridZero
    readonly property color gridLine:  OvSkin.gridLine
    readonly property color gridText:  OvSkin.gridText
    readonly property color menuBg:  OvSkin.menuBg
    readonly property color off:     OvSkin.off
    readonly property color dotOff:  OvSkin.off
    readonly property color scDim:   OvSkin.scDim
    readonly property color pqDim:   OvSkin.pqDim

    // design space: #wrap is 1040 x 772 in the CSS
    readonly property real designW: 1040
    readonly property real designH: 772
    // Measured off the reference render, not guessed: in web_fx/index.html the
    // deck's top border sits on row 666 of the 772-tall design, so the EQ zone
    // is 666 px and the deck is 106.  It was 110 here, which made every EQ plot
    // 2 px shorter than the page: the plot rect, the dB grid, the ruler labels
    // and the curve all sat a few pixels off.
    readonly property real deckH:   106
    readonly property real headerH: 56
    readonly property real barH:    32
    readonly property real pitW:    640

    readonly property string displayFont: "OCR A"
    readonly property string uiFont:      "Inter"

    // QML's font.pixelSize is an int, so a 10.5 px label would round to 10 and
    // come out ~8 % narrow.  pointSize is a real, so it is used instead — but
    // pointSize is NOT device independent: a font at pointSize p renders at
    //     p * logicalDpi / 72   logical pixels
    // while every rect in this design is in logical pixels.  At the usual
    // 96 dpi that is the p * 4/3 relation the CSS sizes were chosen for; on a
    // scaled display (logicalDpi = 96 * scale) the same pointSize would render
    // scale times too large and the text would overflow its layout.
    //
    // `ovUiScale` is set from C++ as logicalDpi / 96, so the conversion holds
    // on any display.  Without it (e.g. a bare QML viewer) it defaults to 1.
    readonly property real uiScale: (typeof ovUiScale !== "undefined" && ovUiScale > 0)
                                    ? ovUiScale : 1.0

    // Qt keeps logicalDotsPerInch at 96 when the desktop scales via
    // QT_SCALE_FACTOR / devicePixelRatio — it scales the whole item tree,
    // fonts included — so pointSize needs no correction there (measured: a
    // header label is 61 logical px at scale 1 and 62 at scale 2 with or
    // without this division).  Only a genuinely dense X server that reports,
    // say, 192 dpi with no Qt scaling needs it, and there pointSize would
    // otherwise render twice as tall as the rects around it.
    //
    // The deadband keeps ordinary servers (100, 109 dpi …) on the exact
    // CSS-derived sizes instead of drifting a few percent.
    readonly property bool  dpiCorrection: uiScale > 1.05 || uiScale < 0.95

    function pt (cssPx) { return cssPx * 0.75 / (dpiCorrection ? uiScale : 1.0) }

    function alpha (c, a) { return Qt.rgba (c.r, c.g, c.b, a) }
}

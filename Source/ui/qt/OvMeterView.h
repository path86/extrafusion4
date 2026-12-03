#pragma once
// ============================================================
//  Overteon Qt/QML UI — header meter pod.
//
//  Port of the #hpod SVG in web_fx/index.html: four hooked paths
//  (OUT L/R in pink, IN L/R in teal) with a trailing peak-hold bar,
//  plus the harmonic-ratio ring in the middle.  Painted with QPainter
//  because the paths need per-fraction trimming, which the SVG dash
//  trick did in the browser.
// ============================================================
#include <QQuickPaintedItem>
#include <QImage>
#include <QColor>

#include "OvSource.h"   // OvMeters, the latched target
#include "OvBallistics.h"   // ovb::Fall — the shared ballistics
#include <QSize>
#include <QVector>
#include <QPainterPath>
#include <QTimer>
#include <chrono>

class OvEngine;

class OvMeterView : public QQuickPaintedItem
{
    Q_OBJECT

    Q_PROPERTY(OvEngine* engine READ engine WRITE setEngine NOTIFY engineChanged)

    /// True while the pointer is over the pod.  Turns the monitor ring green and
    /// replaces the percentage read-out with the word SETTINGS — the pod is the
    /// entry to the display settings panel, and this is the whole of the
    /// affordance: the ring keeps drawing, so it still reads as a meter.
    Q_PROPERTY(bool settingsHover READ settingsHover WRITE setSettingsHover NOTIFY settingsHoverChanged)

    /// Skin colours.  OvHeader.qml binds these to OvTheme; the defaults are the
    /// reference page's, so a C++-only instantiation still draws the old pod.
    Q_PROPERTY(QColor outBright READ outBright WRITE setOutBright NOTIFY coloursChanged)
    Q_PROPERTY(QColor outTrail  READ outTrail  WRITE setOutTrail  NOTIFY coloursChanged)
    Q_PROPERTY(QColor inBright  READ inBright  WRITE setInBright  NOTIFY coloursChanged)
    Q_PROPERTY(QColor inTrail   READ inTrail   WRITE setInTrail   NOTIFY coloursChanged)
    Q_PROPERTY(QColor track     READ track     WRITE setTrack     NOTIFY coloursChanged)
    Q_PROPERTY(QColor label     READ label     WRITE setLabel     NOTIFY coloursChanged)
    Q_PROPERTY(QColor pct       READ pct       WRITE setPct       NOTIFY coloursChanged)
    Q_PROPERTY(QColor settingsColour READ settingsColour WRITE setSettingsColour NOTIFY coloursChanged)
    Q_PROPERTY(QColor guide     READ guide     WRITE setGuide     NOTIFY coloursChanged)
    Q_PROPERTY(QColor harmGreen READ harmGreen WRITE setHarmGreen NOTIFY coloursChanged)
    Q_PROPERTY(QColor harmAmber READ harmAmber WRITE setHarmAmber NOTIFY coloursChanged)
    Q_PROPERTY(QColor harmRed   READ harmRed   WRITE setHarmRed   NOTIFY coloursChanged)
    Q_PROPERTY(QColor limit     READ limit     WRITE setLimit     NOTIFY coloursChanged)

public:
    explicit OvMeterView (QQuickItem* parent = nullptr);

    OvEngine* engine() const { return m_engine; }
    void setEngine (OvEngine*);

    bool settingsHover() const { return m_settingsHover; }
    void setSettingsHover (bool);

    QColor outBright() const { return m_outBright; }
    QColor outTrail() const  { return m_outTrail; }
    QColor inBright() const  { return m_inBright; }
    QColor inTrail() const   { return m_inTrail; }
    QColor track() const     { return m_track; }
    QColor label() const     { return m_label; }
    QColor pct() const       { return m_pct; }
    QColor settingsColour() const { return m_settingsColour; }
    QColor guide() const     { return m_guide; }
    QColor harmGreen() const { return m_harmGreen; }
    QColor harmAmber() const { return m_harmAmber; }
    QColor harmRed() const   { return m_harmRed; }
    QColor limit() const     { return m_limit; }

    void setOutBright (const QColor&);
    void setOutTrail (const QColor&);
    void setInBright (const QColor&);
    void setInTrail (const QColor&);
    void setTrack (const QColor&);
    void setLabel (const QColor&);
    void setPct (const QColor&);
    void setSettingsColour (const QColor&);
    void setGuide (const QColor&);
    void setHarmGreen (const QColor&);
    void setHarmAmber (const QColor&);
    void setHarmRed (const QColor&);
    void setLimit (const QColor&);

    void paint (QPainter*) override;

signals:
    void engineChanged();
    void settingsHoverChanged();
    void coloursChanged();

    /// Emitted when a fresh measurement has arrived; the view advances and
    /// repaints once for it.
    void advanceRequested();

private:
    void advance (double dtSeconds);

    bool m_settingsHover = false;

    QColor m_outBright { QStringLiteral ("#fa3c7f") };
    QColor m_outTrail  { QStringLiteral ("#6f2946") };
    QColor m_inBright  { QStringLiteral ("#23ecd7") };
    QColor m_inTrail   { QStringLiteral ("#155d58") };
    QColor m_track     { QStringLiteral ("#2c313b") };
    QColor m_label     { QStringLiteral ("#7a8290") };
    QColor m_pct       { QStringLiteral ("#f2f4f8") };
    QColor m_settingsColour { QStringLiteral ("#33d17a") };
    QColor m_guide     { QStringLiteral ("#3b4350") };
    QColor m_harmGreen { QStringLiteral ("#23ecd7") };
    QColor m_harmAmber { QStringLiteral ("#f0a23b") };
    QColor m_harmRed   { QStringLiteral ("#fa3c7f") };
    QColor m_limit     { QStringLiteral ("#ff2a44") };

    /// A colour changed: drop the cached glow layers, repaint, notify QML.
    void invalidateColours();
    QColor harmColor (double f) const;

    /// The pod graphics.  `glowOnly` marks the pre-blur pass that produces the
    /// feGaussianBlur halo drawn underneath the sharp layer.
    /// Which parts of the pod to draw.
    ///
    /// The design filters two groups with DIFFERENT amounts:
    ///     <filter id="neon">     feGaussianBlur stdDeviation="1.7"  <- bars+dots
    ///     <filter id="harmGlow"> feGaussianBlur stdDeviation="2.5"  <- the ring
    /// each merged as <feMergeNode in="b"/><feMergeNode in="SourceGraphic"/>,
    /// i.e. a blurred copy underneath the sharp one.  So the halo is built as
    /// two separate blurred images, each from its own group.
    enum PodPass { Sharp, GlowBars, GlowRing };
    void drawPod (QPainter* g, PodPass pass);

    /// Everything the pod draws, quantised, so a repaint can be skipped when
    /// nothing moved.
    quint64 stateKey() const;


    /// The last measurement, latched when it arrived.  The display moves
    /// towards this at its own rate; see the note in the constructor.
    OvMeters m_target;

    OvEngine* m_engine = nullptr;

    // One channel of the composite meter.  Mirrors the design exactly:
    //   level     the instantaneous level  -> the bright bar   (#bOL …)
    //   peak      the peak hold            -> the dim trail    (#pOL …)
    //   holdUntil when the trail stops holding and starts falling
    //   the cap dot (#cOL …) rides the trail tip, i.e. the peak position
    struct Channel
    {
        QPainterPath path;
        // The hook path flattened once (QPainterPath::pointAtPercent is O(n),
        // and trimming three paths per bar per frame called it 1600 times a
        // frame).  Trimming now copies a prefix of this polyline.
        QVector<QPointF> poly;
        double level = 0.0;
        double peak = 0.0;
        double holdUntil = 0.0;   // seconds
    };

    Channel m_outL, m_outR, m_inL, m_inR;
    double  m_harmFrac = 0.0;
    /// Limiter ring: 0..1 of a full counter-clockwise turn, and the dB that
    /// full turn represents (6/12/24/48/96, from Settings).
    double  m_limitFrac = 0.0;
    int     m_grRange = 12;

    // MODE mirrored from the engine each advance so this view does not have to
    // hold a second connection to the settings signal.  0 = RMS, 1 = TRANSIENT.
    // The ring has no display smoothing of its own any more: the mode picks
    // which measurement is drawn.
    int     m_harmMode = 1;
    double  m_clock = 0.0;
    std::chrono::steady_clock::time_point m_last {};
    QTimer  m_timer;
    // Two halos: the design blurs two groups by different amounts.
    QImage  m_barsLayer, m_barsBlur;
    QImage  m_ringLayer, m_ringBlur;
    // The glow only has to be re-blurred when the pod's own pixels change;
    // re-running a separable Gaussian over the whole pod every frame cost
    // ~15 fps.
    quint64 m_glowKey = 0;
    /// The same key restricted to what APPEARS or DISAPPEARS — bars, cap dots,
    /// ring arcs, the settings hover.  Those changes bypass the 30 Hz throttle,
    /// because the frame that removes them is the last one that will be asked
    /// for: without an immediate rebuild the cached halo kept a blurred dot at
    /// the bottom of the meter until an unrelated repaint.
    quint64 m_glowStructKey = ~quint64 (0);
    std::chrono::steady_clock::time_point m_glowBuiltAt {};
};

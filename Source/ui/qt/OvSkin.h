#pragma once
// ============================================================================
//  OvSkin — the theme model for the Qt editor and OvThemeManager.
//
//  New themes are .evp files (eHarmful Visual Preset): a small TOML document
//  with the 13 base colours and display id.
//
//      format = "evp"
//      version = 1
//      displayId = "..."
//      [colors]
//      bg = "#RRGGBB"
//      ...
//
//  Legacy .ehv files are the complete HTML customizer page, with the same 13
//  colours in <script id="skinData">.  Reading an .ehv always converts its
//  skinData to .evp first, then applies that .evp; the page itself is never
//  executed.
//
//  Nine more colours are derived at load with the same skinMix() maths the
//  original WebView customizer used; all 22 are exposed to QML.
//
//  Where it looks (first hit wins, unless EHARMFUL_THEME / EHARMFUL_SKIN /
//  OVERTEON_SKIN names one explicitly):
//
//      ~/.config/eHarmful/                 (Linux; %APPDATA%/eHarmful on
//      ~/Library/Application Support/eHarmful  Windows; macOS)
//      <exe>/skins/
//
//  QML sees it as the `OvSkin` context property; OvTheme.qml binds every
//  colour token to it.  There is no 48-byte limit on displayId here: the
//  header elides a long id, and the file keeps the whole string.
// ============================================================================
#include <QColor>
#include <QObject>
#include <QString>
#include <QStringList>
#include <QVariantMap>

class OvSkin : public QObject
{
    Q_OBJECT

    Q_PROPERTY(QColor bg      READ bg      NOTIFY skinChanged)
    Q_PROPERTY(QColor bg2     READ bg2     NOTIFY skinChanged)
    Q_PROPERTY(QColor panel   READ panel   NOTIFY skinChanged)
    Q_PROPERTY(QColor line    READ line    NOTIFY skinChanged)
    Q_PROPERTY(QColor ink     READ ink     NOTIFY skinChanged)
    Q_PROPERTY(QColor dim     READ dim     NOTIFY skinChanged)
    Q_PROPERTY(QColor faint   READ faint   NOTIFY skinChanged)
    Q_PROPERTY(QColor sc      READ sc      NOTIFY skinChanged)
    Q_PROPERTY(QColor pq      READ pq      NOTIFY skinChanged)
    Q_PROPERTY(QColor amber   READ amber   NOTIFY skinChanged)
    Q_PROPERTY(QColor grid    READ grid    NOTIFY skinChanged)
    Q_PROPERTY(QColor gridM   READ gridM   NOTIFY skinChanged)
    Q_PROPERTY(QColor settings READ settings NOTIFY skinChanged)

    Q_PROPERTY(QColor gridMinor READ gridMinor NOTIFY skinChanged)
    Q_PROPERTY(QColor gridMajor READ gridMajor NOTIFY skinChanged)
    Q_PROPERTY(QColor gridZero  READ gridZero  NOTIFY skinChanged)
    Q_PROPERTY(QColor gridLine  READ gridLine  NOTIFY skinChanged)
    Q_PROPERTY(QColor gridText  READ gridText  NOTIFY skinChanged)
    Q_PROPERTY(QColor off       READ off       NOTIFY skinChanged)
    Q_PROPERTY(QColor menuBg    READ menuBg    NOTIFY skinChanged)
    Q_PROPERTY(QColor scDim     READ scDim     NOTIFY skinChanged)
    Q_PROPERTY(QColor pqDim     READ pqDim     NOTIFY skinChanged)

    Q_PROPERTY(QVariantMap colors READ colours NOTIFY skinChanged)
    Q_PROPERTY(QStringList themes READ themes NOTIFY themesChanged)
    Q_PROPERTY(QString displayId  READ displayId  NOTIFY skinChanged)
    Q_PROPERTY(QString source     READ source     NOTIFY skinChanged)
    Q_PROPERTY(QString sourceName READ sourceName NOTIFY skinChanged)
    Q_PROPERTY(QString status     READ status     NOTIFY skinChanged)
    Q_PROPERTY(QString folderPath READ folderPath NOTIFY skinChanged)
    Q_PROPERTY(bool    hasSkin    READ hasSkin    NOTIFY skinChanged)

public:
    explicit OvSkin (QObject* parent = nullptr);

    QColor bg() const       { return m_c[Bg]; }
    QColor bg2() const      { return m_c[Bg2]; }
    QColor panel() const    { return m_c[Panel]; }
    QColor line() const     { return m_c[Line]; }
    QColor ink() const      { return m_c[Ink]; }
    QColor dim() const      { return m_c[Dim]; }
    QColor faint() const    { return m_c[Faint]; }
    QColor sc() const       { return m_c[Sc]; }
    QColor pq() const       { return m_c[Pq]; }
    QColor amber() const    { return m_c[Amber]; }
    QColor grid() const     { return m_c[Grid]; }
    QColor gridM() const    { return m_c[GridM]; }
    QColor settings() const { return m_c[Settings]; }

    QColor gridMinor() const { return m_c[GridMinor]; }
    QColor gridMajor() const { return m_c[GridMajor]; }
    QColor gridZero() const  { return m_c[GridZero]; }
    QColor gridLine() const  { return m_c[GridLine]; }
    QColor gridText() const  { return m_c[GridText]; }
    QColor off() const       { return m_c[Off]; }
    QColor menuBg() const    { return m_c[MenuBg]; }
    QColor scDim() const     { return m_c[ScDim]; }
    QColor pqDim() const     { return m_c[PqDim]; }

    QVariantMap colours() const;
    QStringList themes() const;

    QString displayId() const  { return m_displayId; }
    QString source() const     { return m_source; }
    QString sourceName() const;
    QString status() const     { return m_status; }
    QString folderPath() const { return m_folder; }
    bool    hasSkin() const    { return m_hasSkin; }

    /// Load one .evp theme.  Legacy .ehv / .json / .html themes are converted
    /// to .evp first.  status() explains errors.
    Q_INVOKABLE bool load (const QString& path);
    /// Re-read the current file, or fall back to the default search if none.
    Q_INVOKABLE bool reload();
    /// Apply the first file found in the default locations.
    Q_INVOKABLE bool loadDefault();
    /// Back to the built-in palette.
    Q_INVOKABLE void clear();
    /// Create the theme folder if needed and open it in the file manager.
    Q_INVOKABLE void openFolder();

    /// The 13 stored colours as a QML-friendly map (used by Theme Manager).
    Q_INVOKABLE QVariantMap defaultColours() const;

    /// Write the CURRENT palette (including an unsaved preview) as
    /// <folder>/<name>.evp.  Returns false and sets status() on error.
    Q_INVOKABLE bool saveTheme (const QString& name);
    /// Export the current .evp palette as a legacy HTML .ehv (EVP -> EHV).
    Q_INVOKABLE bool saveLegacyTheme (const QString& name);
    Q_INVOKABLE bool loadTheme (const QString& name);
    Q_INVOKABLE bool deleteTheme (const QString& name);

    /// Apply a live preview (Theme Manager edits before SAVE).  This does not
    /// touch source()/hasSkin(); revert() restores the file or the defaults.
    Q_INVOKABLE void preview (const QVariantMap& colours, const QString& displayId);
    Q_INVOKABLE void revert();

signals:
    void skinChanged();
    void themesChanged();

private:
    // Base colours, in SKIN_META order.
    enum : int
    {
        Bg, Bg2, Panel, Line, Ink, Dim, Faint,
        Sc, Pq, Amber, Grid, GridM, Settings,
        BaseCount,
        GridMinor = BaseCount, GridMajor, GridZero, GridLine, GridText,
        Off, MenuBg, ScDim, PqDim, ColourCount
    };

    void setDefaults();
    void derivePalette();
    bool readFile (const QString& absolutePath);
    static bool extractSkinJson (const QByteArray& html, QByteArray& json);
    /// Convert .ehv HTML / legacy JSON into the .evp text applied by readFile.
    static bool toEvp (const QByteArray& raw, QByteArray& evp,
                       bool& converted, QString& error);
    /// Serialise the current palette (not a preview map) as .evp.
    QByteArray makeEvp() const;
    static QColor mix (const QColor& a, const QColor& b, int percent);
    QStringList candidates() const;
    static QStringList dirsInOrder();
    static QString sanitiseThemeName (const QString& name);
    QString themePath (const QString& name) const;
    static bool builtinIndex (const QString& name, int& index);
    void applyBuiltin (int index);

    QColor   m_c[ColourCount];
    QString  m_displayId;
    QString  m_source;
    QString  m_status = QStringLiteral ("DEFAULT PALETTE");
    QString  m_folder;
    QString  m_builtin;
    bool     m_hasSkin = false;
};

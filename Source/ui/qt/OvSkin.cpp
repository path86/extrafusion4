#include "OvSkin.h"

#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QSaveFile>
#include <QJsonDocument>
#include <QJsonObject>
#include <QJsonParseError>
#include <QJsonValue>
#include <QRegularExpression>
#include <QSet>
#include <QDesktopServices>
#include <QUrl>
#include <QCoreApplication>
#include <QMap>

#include <cmath>
#include <iterator>

namespace
{
    // SKIN_META order, exactly as the WebView customizer writes it.
    const char* const kBaseKeys[] = {
        "bg", "bg2", "panel", "line", "ink", "dim", "faint",
        "sc", "pq", "amber", "grid", "gridM", "settings"
    };

    // Built-in themes.  Vladimir is the default: a cool, low-contrast palette
    // derived from the Vladimir Audio logo (muted cyan, ice white, steel blue,
    // near-black blue-grey).  Overteonlike is the original Overteon palette.
    const char* const kVladimirHex[] = {
        // Cool, low-contrast Vladimir palette: near-black blue-grey frame,
        // muted cyan primary, ice-white secondary, steel-blue third accent.
        // No amber, no red, no warm neutrals.
        "#101416", "#161B1E", "#1C2327", "#2A3439", "#DCE6E9", "#96A6AC",
        "#66767C", "#7FD8CF", "#C4D6DA", "#90A9BB", "#172125", "#212E34",
        "#74C9C2"
    };
    const char* const kOverteonHex[] = {
        "#16181D", "#1C1F26", "#1F232B", "#2C313B", "#E7EBF2", "#8B93A3",
        "#5B6473", "#FF5C8A", "#43D9C4", "#F0A23B", "#252A33", "#2E3440",
        "#33D17A"
    };
    const char* const kBuiltinNames[] = { "Vladimir", "Overteonlike" };
    const char* const* const kBuiltinHex[] = { kVladimirHex, kOverteonHex };

    QString firstEnv (const char* const* names, int count)
    {
        for (int i = 0; i < count; ++i)
        {
            const QString v = qEnvironmentVariable (names[i]);
            if (! v.trimmed().isEmpty())
                return v.trimmed();
        }
        return {};
    }

    QStringList namesInDirectory (const QString& dirPath)
    {
        QStringList out;
        const QDir dir (dirPath);
        if (! dir.exists())
            return out;

        // New .evp themes first; then legacy .ehv HTML for conversion.
        static const char* const kThemeNames[] = {
            "eHarmful Theme.evp", "eHarmful Skin.evp", "theme.evp", "skin.evp",
            "eHarmful Theme.ehv", "eHarmful Skin.ehv", "theme.ehv", "skin.ehv"
        };
        for (const char* name : kThemeNames)
        {
            const QString p = dir.filePath (QString::fromLatin1 (name));
            if (QFileInfo (p).isFile())
                out << p;
        }

        // Do not auto-load an arbitrary *.evp/*.ehv: saving a theme from Theme
        // Manager must not silently replace the built-in default on the next
        // launch.  Delete a file named one of the four exact names above (or
        // set EHARMFUL_THEME) to choose the startup theme.

        // Legacy files from the HTML customizer.  Read-only compatibility;
        // Theme Manager never writes these.
        static const char* const kLegacyNames[] = {
            "eHarmful Skin.html", "eHarmful Skin.json",
            "eHarmful-Skin.html", "eHarmful-Skin.json",
            "Overteon Skin.html", "Overteon Skin.json",
            "skin.html", "skin.json"
        };
        for (const char* name : kLegacyNames)
        {
            const QString p = dir.filePath (QString::fromLatin1 (name));
            if (QFileInfo (p).isFile())
                out << p;
        }

        const auto legacy = dir.entryInfoList (
            QStringList { QStringLiteral ("Overteon-Skin-[0-9]*.html"),
                          QStringLiteral ("eHarmful-Skin-[0-9]*.html") },
            QDir::Files | QDir::Readable, QDir::Time);
        for (const QFileInfo& fi : legacy)
            out << fi.absoluteFilePath();

        return out;
    }

    // .evp is a TOML subset: top-level strings, then a [colors] table.
    QString evpEscape (const QString& s)
    {
        QString out;
        for (const QChar c : s)
        {
            switch (c.unicode())
            {
                case '\\': out += QStringLiteral ("\\\\"); break;
                case '"':  out += QStringLiteral ("\\\""); break;
                case '\n': out += QStringLiteral ("\\n"); break;
                case '\r': out += QStringLiteral ("\\r"); break;
                case '\t': out += QStringLiteral ("\\t"); break;
                default:   out += c; break;
            }
        }
        return out;
    }

    QString evpUnescape (const QString& s)
    {
        QString out;
        for (int i = 0; i < s.size(); ++i)
        {
            if (s[i] != QLatin1Char ('\\') || i + 1 >= s.size())
            {
                out += s[i];
                continue;
            }
            const QChar n = s[++i];
            if (n == QLatin1Char ('n')) out += QLatin1Char ('\n');
            else if (n == QLatin1Char ('r')) out += QLatin1Char ('\r');
            else if (n == QLatin1Char ('t')) out += QLatin1Char ('\t');
            else out += n;
        }
        return out;
    }

    QByteArray evpBuild (const QStringList& colours, const QString& displayId)
    {
        QString out = QStringLiteral ("# eHarmful Visual Preset (.evp)\n"
                                      "format = \"evp\"\n"
                                      "version = 1\n"
                                      "displayId = \"");
        out += evpEscape (displayId);
        out += QStringLiteral ("\"\n\n[colors]\n");
        for (int i = 0; i < int (std::size (kBaseKeys)); ++i)
        {
            out += QString::fromLatin1 (kBaseKeys[i]);
            out += QStringLiteral (" = \"");
            out += i < colours.size() ? colours[i] : QStringLiteral ("#000000");
            out += QStringLiteral ("\"\n");
        }
        return out.toUtf8();
    }

    bool evpParse (const QByteArray& evp, QMap<QString, QString>& colours,
                   QString& displayId, QString& error)
    {
        colours.clear();
        displayId.clear();
        error.clear();

        bool inColours = false;
        const QString text = QString::fromUtf8 (evp);
        for (const QString& sourceLine : text.split (QLatin1Char ('\n')))
        {
            const QString line = sourceLine.trimmed();
            if (line.isEmpty() || line.startsWith (QLatin1Char ('#'))
                || line.startsWith (QLatin1Char (';')))
                continue;

            if (line.startsWith (QLatin1Char ('[')) && line.endsWith (QLatin1Char (']')))
            {
                inColours = line.mid (1, line.size() - 2).trimmed().compare (
                                QStringLiteral ("colors"), Qt::CaseInsensitive) == 0;
                continue;
            }

            const int eq = line.indexOf (QLatin1Char ('='));
            if (eq <= 0)
                continue;
            const QString key = line.left (eq).trimmed();
            QString value = line.mid (eq + 1).trimmed();
            if (value.size() >= 2 && value.startsWith (QLatin1Char ('"'))
                && value.endsWith (QLatin1Char ('"')))
                value = evpUnescape (value.mid (1, value.size() - 2));

            if (inColours)
                colours.insert (key, value);
            else if (key == QLatin1String ("displayId"))
                displayId = value;
            else if (key == QLatin1String ("format")
                     && value.compare (QStringLiteral ("evp"), Qt::CaseInsensitive) != 0)
                error = QStringLiteral ("unsupported format");
        }

        if (colours.isEmpty() && error.isEmpty())
            error = QStringLiteral ("no [colors] table");
        return error.isEmpty();
    }
}

OvSkin::OvSkin (QObject* parent) : QObject (parent)
{
    m_folder = dirsInOrder().value (0);
    setDefaults();
    loadDefault();
}

bool OvSkin::extractSkinJson (const QByteArray& html, QByteArray& json)
{
    // Same element the customizer writes.  Reading the text and handing it to
    // QJsonDocument is the whole safety story: no HTML is rendered, no
    // javascript is run, and a displayId containing </script> is rejected by
    // the JSON parser instead of executing.
    const QString text = QString::fromUtf8 (html);
    static const QRegularExpression re (
        QStringLiteral (R"(<script\b[^>]*\bid\s*=\s*["']skinData["'][^>]*>(.*?)</script\s*>)"),
        QRegularExpression::DotMatchesEverythingOption
            | QRegularExpression::CaseInsensitiveOption);
    const auto match = re.match (text);
    if (! match.hasMatch())
        return false;
    json = match.captured (1).toUtf8();
    return true;
}

bool OvSkin::toEvp (const QByteArray& raw, QByteArray& evp,
                    bool& converted, QString& error)
{
    converted = false;
    error.clear();

    const QByteArray trimmed = raw.trimmed();
    QByteArray json;
    if (trimmed.startsWith ('{'))
    {
        json = trimmed;
        converted = true;
    }
    else if (trimmed.startsWith ('<') || raw.contains ("skinData"))
    {
        if (! extractSkinJson (raw, json))
        {
            error = QStringLiteral ("no skinData block");
            return false;
        }
        converted = true;
    }
    else
    {
        // Already .evp (or an INI/TOML file with a [colors] table).
        evp = raw;
        return true;
    }

    QJsonParseError parseError {};
    const QJsonDocument doc = QJsonDocument::fromJson (json, &parseError);
    if (parseError.error != QJsonParseError::NoError || ! doc.isObject())
    {
        error = QStringLiteral ("invalid skinData JSON");
        return false;
    }

    const QJsonObject root = doc.object();
    QJsonObject colours = root.value (QStringLiteral ("colors")).toObject();
    if (colours.isEmpty() && root.contains (QStringLiteral ("bg")))
        colours = root;

    static const QRegularExpression hexRe (QStringLiteral ("^#[0-9A-Fa-f]{6}$"));
    QStringList values;
    values.reserve (BaseCount);
    for (int i = 0; i < BaseCount; ++i)
    {
        const QString s = colours.value (QString::fromLatin1 (kBaseKeys[i])).toString();
        values << (hexRe.match (s).hasMatch() ? s.toUpper()
                                              : QString::fromLatin1 (kVladimirHex[i]));
    }

    evp = evpBuild (values, root.value (QStringLiteral ("displayId")).toString());
    return true;
}

QByteArray OvSkin::makeEvp() const
{
    QStringList values;
    values.reserve (BaseCount);
    for (int i = 0; i < BaseCount; ++i)
        values << m_c[i].name().toUpper();
    return evpBuild (values, m_displayId);
}

QColor OvSkin::mix (const QColor& a, const QColor& b, int percent)
{
    // JS Math.round(): .5 goes up.  std::round() does the same for the
    // non-negative channel values used here, but floor(x + 0.5) is explicit.
    const auto channel = [percent] (int x, int y)
    {
        return int (std::floor ((x * (100 - percent) + y * percent) / 100.0 + 0.5));
    };
    return QColor (channel (a.red(),   b.red()),
                   channel (a.green(), b.green()),
                   channel (a.blue(),  b.blue()));
}

void OvSkin::applyBuiltin (int index)
{
    const int n = int (std::size (kBuiltinHex));
    if (index < 0 || index >= n)
        index = 0;
    for (int i = 0; i < BaseCount; ++i)
        m_c[i] = QColor (QString::fromLatin1 (kBuiltinHex[index][i]));
    derivePalette();
    m_displayId.clear();
}

bool OvSkin::builtinIndex (const QString& name, int& index)
{
    for (int i = 0; i < int (std::size (kBuiltinNames)); ++i)
    {
        if (name.compare (QString::fromLatin1 (kBuiltinNames[i]), Qt::CaseInsensitive) == 0)
        {
            index = i;
            return true;
        }
    }
    // Friendly aliases.
    if (name.compare (QStringLiteral ("Overteon"), Qt::CaseInsensitive) == 0
        || name.compare (QStringLiteral ("Original"), Qt::CaseInsensitive) == 0)
    {
        index = 1;
        return true;
    }
    return false;
}

void OvSkin::setDefaults()
{
    applyBuiltin (0);
}

void OvSkin::derivePalette()
{
    m_c[GridMinor] = m_c[Grid];
    m_c[GridMajor] = m_c[GridM];
    m_c[GridZero]  = mix (m_c[GridM], m_c[Ink], 18);
    m_c[GridLine]  = mix (m_c[Grid],  m_c[Ink], 8);
    m_c[GridText]  = mix (m_c[GridM], m_c[Ink], 22);
    m_c[Off]       = mix (m_c[Line],  m_c[Ink], 7);
    m_c[MenuBg]    = mix (m_c[Bg],    m_c[Ink], 1);
    m_c[ScDim]     = mix (m_c[Bg],    m_c[Sc],  44);
    m_c[PqDim]     = mix (m_c[Bg],    m_c[Pq],  44);
}

QStringList OvSkin::dirsInOrder()
{
    QStringList dirs;

   #if defined (Q_OS_WIN)
    const QString appData = qEnvironmentVariable ("APPDATA");
    if (! appData.isEmpty())
        dirs << appData + QStringLiteral ("/eHarmful");
   #elif defined (Q_OS_MACOS) || defined (Q_OS_MAC)
    dirs << QDir::homePath() + QStringLiteral ("/Library/Application Support/eHarmful");
   #else
    dirs << QDir::homePath() + QStringLiteral ("/.config/eHarmful");
    dirs << QDir::homePath() + QStringLiteral ("/.local/share/eHarmful");
   #endif

    const QString exeDir = QCoreApplication::applicationDirPath();
    if (! exeDir.isEmpty())
        dirs << exeDir + QStringLiteral ("/skins");

    dirs.removeDuplicates();
    return dirs;
}

QStringList OvSkin::candidates() const
{
    static const char* const kEnvNames[] = {
        "EHARMFUL_THEME", "EHARMFUL_SKIN", "OVERTEON_SKIN"
    };
    const QString env = firstEnv (kEnvNames, 3);

    QStringList out;
    QSet<QString> seen;
    const auto add = [&out, &seen] (const QString& path)
    {
        if (path.isEmpty())
            return;
        const QString abs = QFileInfo (path).absoluteFilePath();
        if (! seen.contains (abs))
        {
            seen.insert (abs);
            out << abs;
        }
    };

    if (! env.isEmpty())
    {
        const QFileInfo fi (env);
        if (fi.isDir())
            for (const QString& p : namesInDirectory (fi.absoluteFilePath()))
                add (p);
        else
            add (env);                      // explicit file, even if missing
        return out;                         // the env var is an instruction
    }

    for (const QString& dir : dirsInOrder())
        for (const QString& p : namesInDirectory (dir))
            add (p);

    // A file dropped next to the editor, e.g. a portable install.
    for (const QString& name : QStringList { QStringLiteral ("eHarmful Theme.evp"),
                                            QStringLiteral ("eHarmful Skin.evp"),
                                            QStringLiteral ("theme.evp"),
                                            QStringLiteral ("skin.evp"),
                                            QStringLiteral ("eHarmful Theme.ehv"),
                                            QStringLiteral ("eHarmful Skin.ehv"),
                                            QStringLiteral ("theme.ehv"),
                                            QStringLiteral ("skin.ehv") })
    {
        const QString p = QDir (QCoreApplication::applicationDirPath()).filePath (name);
        if (QFileInfo (p).isFile())
            add (p);
    }

    return out;
}

bool OvSkin::readFile (const QString& absolutePath)
{
    const QFileInfo fi (absolutePath);
    if (! fi.isFile())
    {
        m_status = QStringLiteral ("SKIN NOT FOUND · ") + absolutePath;
        emit skinChanged();
        return false;
    }
    if (fi.size() > 8 * 1024 * 1024)
    {
        m_status = QStringLiteral ("SKIN TOO LARGE · ") + fi.fileName();
        emit skinChanged();
        return false;
    }

    QFile file (absolutePath);
    if (! file.open (QIODevice::ReadOnly))
    {
        m_status = QStringLiteral ("CANNOT READ · ") + fi.fileName();
        emit skinChanged();
        return false;
    }
    QByteArray raw = file.readAll();
    if (raw.startsWith ("\xEF\xBB\xBF"))
        raw.remove (0, 3);

    // Every read ends in the same .evp representation.  A legacy .ehv (HTML)
    // or .json is converted first; a native .evp is already there.
    QByteArray evp;
    bool converted = false;
    QString conversionError;
    if (! toEvp (raw, evp, converted, conversionError))
    {
        m_status = QStringLiteral ("CONVERT FAILED · ") + conversionError
                 + QStringLiteral (" · ") + fi.fileName();
        emit skinChanged();
        return false;
    }

    QMap<QString, QString> values;
    QString id;
    QString evpError;
    if (! evpParse (evp, values, id, evpError))
    {
        m_status = QStringLiteral ("INVALID .evp · ") + evpError
                 + QStringLiteral (" · ") + fi.fileName();
        emit skinChanged();
        return false;
    }

    static const QRegularExpression hexRe (
        QStringLiteral ("^#[0-9A-Fa-f]{6}$"));

    int loaded = 0;
    for (int i = 0; i < BaseCount; ++i)
    {
        const QString key = QString::fromLatin1 (kBaseKeys[i]);
        const QString s = values.value (key);
        if (hexRe.match (s).hasMatch())
        {
            m_c[i] = QColor (s);
            ++loaded;
        }
        else
        {
            m_c[i] = QColor (QString::fromLatin1 (kVladimirHex[i]));
        }
    }
    derivePalette();

    m_displayId = id;
    m_source  = fi.absoluteFilePath();
    m_folder  = fi.absolutePath();
    m_builtin.clear();
    m_hasSkin = true;
    m_status  = converted
                    ? QStringLiteral ("CONVERTED · .ehv/.json → .evp · %1")
                          .arg (fi.fileName())
                    : QStringLiteral ("LOADED %1/%2 · .evp · %3")
                          .arg (loaded).arg (BaseCount).arg (fi.fileName());
    emit skinChanged();
    emit themesChanged();
    return true;
}

bool OvSkin::load (const QString& path)
{
    const QString abs = QFileInfo (path).absoluteFilePath();
    return readFile (abs);
}

bool OvSkin::loadDefault()
{
    const QStringList list = candidates();
    for (const QString& path : list)
        if (QFileInfo (path).isFile())
            return readFile (path);

    applyBuiltin (0);
    m_source.clear();
    m_builtin = QString::fromLatin1 (kBuiltinNames[0]);
    m_hasSkin = true;
    m_status = list.isEmpty()
                   ? QStringLiteral ("BUILT-IN · ") + m_builtin
                   : QStringLiteral ("BUILT-IN · ") + m_builtin + QStringLiteral (" · no theme in ")
                         + QFileInfo (list.first()).absolutePath();
    emit skinChanged();
    return false;
}

bool OvSkin::reload()
{
    if (! m_source.isEmpty() && QFileInfo (m_source).isFile())
        return readFile (m_source);
    return loadDefault();
}

void OvSkin::clear()
{
    applyBuiltin (0);
    m_source.clear();
    m_builtin = QString::fromLatin1 (kBuiltinNames[0]);
    m_hasSkin = true;
    m_status = QStringLiteral ("BUILT-IN · ") + m_builtin;
    emit skinChanged();
}

QVariantMap OvSkin::colours() const
{
    QVariantMap m;
    for (int i = 0; i < BaseCount; ++i)
        m.insert (QString::fromLatin1 (kBaseKeys[i]), m_c[i].name().toUpper());
    return m;
}

QStringList OvSkin::themes() const
{
    QStringList out;
    for (const char* name : kBuiltinNames)
        out << QString::fromLatin1 (name);

    const QDir dir (m_folder);
    if (dir.exists())
    {
        QStringList files;
        const auto entries = dir.entryInfoList (
            QStringList { QStringLiteral ("*.evp"), QStringLiteral ("*.ehv") },
            QDir::Files | QDir::Readable, QDir::Name);
        for (const QFileInfo& fi : entries)
            files << fi.completeBaseName();
        files.sort (Qt::CaseInsensitive);
        for (const QString& name : files)
            if (! out.contains (name, Qt::CaseInsensitive))
                out << name;
    }
    return out;
}

QVariantMap OvSkin::defaultColours() const
{
    QVariantMap m;
    for (int i = 0; i < BaseCount; ++i)
        m.insert (QString::fromLatin1 (kBaseKeys[i]),
                  QColor (QString::fromLatin1 (kVladimirHex[i])).name().toUpper());
    return m;
}

QString OvSkin::sanitiseThemeName (const QString& name)
{
    QString n = name.trimmed();
    static const QRegularExpression extension (
        QStringLiteral ("\\.(evp|ehv|json|html)$"),
        QRegularExpression::CaseInsensitiveOption);
    n.remove (extension);

    static const QRegularExpression bad (
        QStringLiteral ("[\\\\/:*?\"<>|\\x00-\\x1f]"));
    n.replace (bad, QStringLiteral ("-"));
    n = n.trimmed();
    while (n.startsWith (QLatin1Char ('.')))
        n.remove (0, 1);
    if (n.isEmpty())
        n = QStringLiteral ("theme");
    return n.left (80);
}

QString OvSkin::themePath (const QString& name) const
{
    QString dir = m_folder;
    if (dir.isEmpty())
        dir = dirsInOrder().value (0);
    return QDir (dir).filePath (sanitiseThemeName (name) + QStringLiteral (".evp"));
}

bool OvSkin::saveTheme (const QString& name)
{
    if (m_folder.isEmpty())
        m_folder = dirsInOrder().value (0);
    if (m_folder.isEmpty())
    {
        m_status = QStringLiteral ("NO THEME FOLDER");
        emit skinChanged();
        return false;
    }
    if (! QDir().mkpath (m_folder))
    {
        m_status = QStringLiteral ("CANNOT CREATE · ") + m_folder;
        emit skinChanged();
        return false;
    }

    int builtin = -1;
    if (builtinIndex (sanitiseThemeName (name), builtin))
    {
        m_status = QStringLiteral ("RESERVED NAME · ") + QString::fromLatin1 (kBuiltinNames[builtin]);
        emit skinChanged();
        return false;
    }

    // New themes are .evp.  Legacy .ehv is read-only and is converted on load.
    const QString path = themePath (name);
    QSaveFile file (path);
    if (! file.open (QIODevice::WriteOnly))
    {
        m_status = QStringLiteral ("CANNOT WRITE · ") + QFileInfo (path).fileName();
        emit skinChanged();
        return false;
    }
    const QByteArray payload = makeEvp();
    if (file.write (payload) != payload.size() || ! file.commit())
    {
        m_status = QStringLiteral ("CANNOT WRITE · ") + QFileInfo (path).fileName();
        emit skinChanged();
        return false;
    }

    m_source  = QFileInfo (path).absoluteFilePath();
    m_folder  = QFileInfo (path).absolutePath();
    m_builtin.clear();
    m_hasSkin = true;
    m_status  = QStringLiteral ("SAVED · ") + QFileInfo (path).fileName();
    emit skinChanged();
    emit themesChanged();
    return true;
}

bool OvSkin::saveLegacyTheme (const QString& name)
{
    // EVP -> EHV.  The skin designer's current .evp palette is written into
    // the original customizer HTML template; this is the inverse of readFile's
    // legacy conversion.  It does not replace the current .evp source.
    if (m_folder.isEmpty())
        m_folder = dirsInOrder().value (0);
    if (m_folder.isEmpty())
    {
        m_status = QStringLiteral ("NO THEME FOLDER");
        emit skinChanged();
        return false;
    }
    if (! QDir().mkpath (m_folder))
    {
        m_status = QStringLiteral ("CANNOT CREATE · ") + m_folder;
        emit skinChanged();
        return false;
    }

    QFile templateFile (QStringLiteral (":/skins/Overteon-Skin-Customizer.html"));
    if (! templateFile.open (QIODevice::ReadOnly))
    {
        m_status = QStringLiteral ("EHV TEMPLATE MISSING");
        emit skinChanged();
        return false;
    }
    QString html = QString::fromUtf8 (templateFile.readAll());

    static const QRegularExpression skinBlock (
        QStringLiteral (R"(<script\b[^>]*\bid\s*=\s*["']skinData["'][^>]*>(.*?)</script\s*>)"),
        QRegularExpression::DotMatchesEverythingOption
            | QRegularExpression::CaseInsensitiveOption);
    const auto match = skinBlock.match (html);
    if (! match.hasMatch())
    {
        m_status = QStringLiteral ("EHV TEMPLATE HAS NO skinData");
        emit skinChanged();
        return false;
    }

    QJsonObject colours;
    for (int i = 0; i < BaseCount; ++i)
        colours.insert (QString::fromLatin1 (kBaseKeys[i]), m_c[i].name().toUpper());
    QJsonObject root;
    root.insert (QStringLiteral ("colors"), colours);
    root.insert (QStringLiteral ("displayId"), m_displayId);

    QByteArray json = QJsonDocument (root).toJson (QJsonDocument::Indented);
    // Keep the display id from terminating the script element.
    json.replace ("&", "\\u0026");
    json.replace ("<", "\\u003C");
    json.replace (">", "\\u003E");
    html.replace (match.capturedStart (1), match.capturedLength (1),
                  QString::fromUtf8 (json));

    // Match the original SAVE output: the page must not start in booting mode.
    html.replace (QStringLiteral (" class=\"booting\""), QString());

    const QString base = sanitiseThemeName (name);
    const QString path = QDir (m_folder).filePath (base + QStringLiteral (".ehv"));
    QSaveFile file (path);
    if (! file.open (QIODevice::WriteOnly))
    {
        m_status = QStringLiteral ("CANNOT WRITE · ") + QFileInfo (path).fileName();
        emit skinChanged();
        return false;
    }
    const QByteArray payload = html.toUtf8();
    if (file.write (payload) != payload.size() || ! file.commit())
    {
        m_status = QStringLiteral ("CANNOT WRITE · ") + QFileInfo (path).fileName();
        emit skinChanged();
        return false;
    }

    m_status = QStringLiteral ("EXPORTED .evp → .ehv · ") + QFileInfo (path).fileName();
    emit skinChanged();
    emit themesChanged();
    return true;
}

bool OvSkin::loadTheme (const QString& name)
{
    int builtin = -1;
    if (builtinIndex (name, builtin))
    {
        applyBuiltin (builtin);
        m_source.clear();
        m_builtin = QString::fromLatin1 (kBuiltinNames[builtin]);
        m_hasSkin = true;
        m_status = QStringLiteral ("BUILT-IN · ") + m_builtin;
        emit skinChanged();
        return true;
    }

    QString path = themePath (name);
    if (! QFileInfo (path).isFile())
    {
        // Legacy .ehv: readFile() converts its skinData to .evp.
        QString dir = m_folder;
        if (dir.isEmpty())
            dir = dirsInOrder().value (0);
        path = QDir (dir).filePath (sanitiseThemeName (name) + QStringLiteral (".ehv"));
    }
    if (! QFileInfo (path).isFile())
    {
        m_status = QStringLiteral ("THEME NOT FOUND · ") + QFileInfo (path).fileName();
        emit skinChanged();
        return false;
    }
    return readFile (path);
}

bool OvSkin::deleteTheme (const QString& name)
{
    int builtin = -1;
    if (builtinIndex (name, builtin))
    {
        m_status = QStringLiteral ("BUILT-IN · cannot delete");
        emit skinChanged();
        return false;
    }

    QString dir = m_folder;
    if (dir.isEmpty())
        dir = dirsInOrder().value (0);
    const QString base = sanitiseThemeName (name);
    const QStringList paths {
        QDir (dir).filePath (base + QStringLiteral (".evp")),
        QDir (dir).filePath (base + QStringLiteral (".ehv"))
    };

    bool found = false;
    bool removedCurrent = false;
    for (const QString& path : paths)
    {
        if (! QFileInfo (path).isFile())
            continue;
        found = true;
        if (! QFile::remove (path))
        {
            m_status = QStringLiteral ("CANNOT DELETE · ") + QFileInfo (path).fileName();
            emit skinChanged();
            return false;
        }
        if (QFileInfo (m_source) == QFileInfo (path))
            removedCurrent = true;
    }
    if (! found)
    {
        m_status = QStringLiteral ("THEME NOT FOUND · ") + base;
        emit skinChanged();
        return false;
    }

    emit themesChanged();
    if (removedCurrent)
        clear();
    return true;
}

void OvSkin::preview (const QVariantMap& colours, const QString& displayId)
{
    static const QRegularExpression hexRe (
        QStringLiteral ("^#[0-9A-Fa-f]{6}$"));
    for (int i = 0; i < BaseCount; ++i)
    {
        const QString key = QString::fromLatin1 (kBaseKeys[i]);
        const QVariant v = colours.value (key);
        const QString s = v.toString();
        if (v.typeId() == QMetaType::QString && hexRe.match (s).hasMatch())
            m_c[i] = QColor (s);
    }
    m_displayId = displayId;
    derivePalette();
    m_status = QStringLiteral ("PREVIEW · unsaved");
    emit skinChanged();
}

void OvSkin::revert()
{
    if (! m_source.isEmpty() && QFileInfo (m_source).isFile())
    {
        readFile (m_source);
        return;
    }

    int builtin = -1;
    if (! m_builtin.isEmpty() && builtinIndex (m_builtin, builtin))
    {
        applyBuiltin (builtin);
        m_source.clear();
        m_status = QStringLiteral ("BUILT-IN · ") + m_builtin;
        emit skinChanged();
        return;
    }
    loadDefault();
}

QString OvSkin::sourceName() const
{
    if (! m_source.isEmpty())
        return QFileInfo (m_source).fileName();
    return m_builtin;
}

void OvSkin::openFolder()
{
    if (m_folder.isEmpty())
        m_folder = dirsInOrder().value (0);
    if (m_folder.isEmpty())
        return;
    QDir().mkpath (m_folder);
    QDesktopServices::openUrl (QUrl::fromLocalFile (m_folder));
}

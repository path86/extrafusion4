// ============================================================
//  ehv-generator — standalone Qt/QML .ehv theme generator.
//
//  Deliberately independent of JUCE and of the audio engine: a small Qt Quick
//  window that reuses OvSkin (the same serializer as the plug-in's Theme
//  Manager) and the existing Theme Manager QML.  The .ehv files it writes go
//  to ~/.config/eHarmful and are picked up by the editor.
// ============================================================
#include <QGuiApplication>
#include <QQmlContext>
#include <QQmlEngine>
#include <QQuickView>
#include <QUrl>
#include <qqml.h>

#ifdef QT_STATIC
#include <QQmlExtensionPlugin>
#include <QtCore/qplugin.h>
Q_IMPORT_QML_PLUGIN (QtQuick2Plugin)
Q_IMPORT_QML_PLUGIN (QtQmlPlugin)
Q_IMPORT_QML_PLUGIN (QtQmlModelsPlugin)
Q_IMPORT_QML_PLUGIN (QtQmlWorkerScriptPlugin)
#  if defined (Q_OS_WIN)
Q_IMPORT_PLUGIN (QWindowsIntegrationPlugin)
#  elif defined (Q_OS_MACOS)
Q_IMPORT_PLUGIN (QCocoaIntegrationPlugin)
#  elif defined (Q_OS_LINUX)
Q_IMPORT_PLUGIN (QXcbIntegrationPlugin)
#  endif
#endif

#include "OvSkin.h"

int main (int argc, char** argv)
{
    QGuiApplication app (argc, argv);
    app.setApplicationName (QStringLiteral ("eHarmful Theme Generator"));
    app.setOrganizationName (QStringLiteral ("Vladimir Audio"));

    QQuickView view;
    view.setResizeMode (QQuickView::SizeRootObjectToView);
    view.setTitle (QStringLiteral ("eHarmful — .ehv Theme Generator"));
    view.setColor (QColor (15, 17, 19));

    // Same context property name and same OvSkin implementation as the plug-in
    // editor, so themes written here are byte-compatible .ehv files.
    OvSkin skin;
    view.rootContext()->setContextProperty (QStringLiteral ("OvSkin"), &skin);

    // qrc has the qmldir beside the QML files rather than under an eHarmful/
    // directory; register the two singletons explicitly for the module import.
    qmlRegisterSingletonType (QUrl (QStringLiteral ("qrc:/qml/OvTheme.qml")),
                              "eHarmful", 1, 0, "OvTheme");
    qmlRegisterSingletonType (QUrl (QStringLiteral ("qrc:/qml/OvMenu.qml")),
                              "eHarmful", 1, 0, "OvMenu");

    view.setSource (QUrl (QStringLiteral ("qrc:/qml/OvThemeGenerator.qml")));
    if (view.status() == QQuickView::Error)
    {
        for (const auto& e : view.errors())
            qCritical().noquote() << e.toString();
        return 1;
    }

    view.resize (1120, 820);
    view.show();
    return app.exec();
}

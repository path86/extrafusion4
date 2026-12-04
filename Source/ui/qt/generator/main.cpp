// ============================================================
//  ehv-generator — standalone Qt/QML .evp theme generator.
//
//  No JUCE, no audio host.  The left sidebar edits OvSkin; the right side is
//  the REAL editor QML (main.qml) driven by a small mock OvSource, so the
//  preview is the same UI the plug-in draws, not a lookalike.
// ============================================================
#include <QApplication>
#include <QQmlContext>
#include <QQmlEngine>
#include <QQuickView>
#include <QScreen>
#include <QUrl>
#include <qqml.h>

#include <memory>

#include "OvEngine.h"
#include "OvGeneratorSource.h"
#include "OvPointer.h"
#include "OvQmlTypes.h"
#include "OvSkin.h"

namespace
{
double uiScale()
{
    if (auto* screen = QGuiApplication::primaryScreen())
        return screen->logicalDotsPerInch() / 96.0;
    return 1.0;
}
}

int main (int argc, char** argv)
{
    QApplication app (argc, argv);
    app.setApplicationName (QStringLiteral ("eHarmful Theme Generator"));
    app.setOrganizationName (QStringLiteral ("Vladimir Audio"));

    QQuickView view;
    view.setResizeMode (QQuickView::SizeRootObjectToView);
    view.setTitle (QStringLiteral ("eHarmful — .evp Theme Generator"));
    view.setColor (QColor (35, 38, 44));

    ovRegisterQmlTypes();

    OvSkin skin;
    auto source = std::make_unique<OvGeneratorSource>();
    auto engine = std::make_unique<OvEngine> (std::move (source));

    auto* pointer = new OvPointer (&view, &app);

    auto* context = view.rootContext();
    context->setContextProperty (QStringLiteral ("OvSkin"), &skin);
    context->setContextProperty (QStringLiteral ("engine"), engine.get());
    context->setContextProperty (QStringLiteral ("OvPointer"), pointer);
    context->setContextProperty (QStringLiteral ("ovUiScale"), uiScale());
    context->setContextProperty (QStringLiteral ("ovVersion"),
                                 QStringLiteral (OVERTEON_VERSION));
    context->setContextProperty (QStringLiteral ("ovNoFrost"),
                                 QVariant (qEnvironmentVariableIsSet ("OVERTEON_NOFROST")));
    context->setContextProperty (QStringLiteral ("ovNoFog"),
                                 QVariant (qEnvironmentVariableIsSet ("OVERTEON_NOFOG")));
    context->setContextProperty (QStringLiteral ("ovCpuFrost"),
                                 QVariant (qEnvironmentVariableIsSet ("OVERTEON_CPUFROST")));

    // qrc has the qmldir beside the QML files rather than under an eHarmful/
    // directory; register the singletons explicitly for the module import.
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

    view.resize (1360, 820);
    view.show();
    return app.exec();
}

// DynamicMenu v1: barra de tareas independiente de Plasma.
// Proceso propio que se ancla al borde inferior con wlr-layer-shell (LayerShellQt).
// SPDX-License-Identifier: GPL-2.0-or-later
#include <QCoreApplication>
#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <qqml.h>
#include "traybridge.h"
#include "barmask.h"
#include "appmodel.h"
#include "shortcut.h"
#include "blurhelper.h"
#include <QQmlContext>

int main(int argc, char *argv[])
{
    // Estilo de Plasma para los menús (fondo y colores correctos fuera de Plasma).
    qputenv("QT_QUICK_CONTROLS_STYLE", "org.kde.desktop");
    QGuiApplication app(argc, argv);
    app.setApplicationName(QStringLiteral("dynamicmenu"));
    app.setOrganizationName(QStringLiteral("GlassImperium"));

    qmlRegisterSingletonInstance<TrayBridge>("org.glassimperium.tray", 1, 0, "TrayBridge",
                                             new TrayBridge(&app));

    QQmlApplicationEngine engine;
    engine.rootContext()->setContextProperty(QStringLiteral("barMask"), new BarMask(&app));
    engine.rootContext()->setContextProperty(QStringLiteral("appModel"), new AppModel(&app));
    engine.rootContext()->setContextProperty(QStringLiteral("launcherShortcut"), new Shortcut(&app));
    engine.rootContext()->setContextProperty(QStringLiteral("blurHelper"), new BlurHelper(&app));
    QObject::connect(&engine, &QQmlApplicationEngine::objectCreationFailed, &app,
                     []() { QCoreApplication::exit(-1); }, Qt::QueuedConnection);
    engine.loadFromModule(QStringLiteral("org.glassimperium.dock"), QStringLiteral("Main"));
    return app.exec();
}

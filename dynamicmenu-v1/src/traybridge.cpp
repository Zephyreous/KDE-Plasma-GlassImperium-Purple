// SPDX-License-Identifier: GPL-2.0-or-later
#include "traybridge.h"

#include <QDBusConnection>
#include <QDBusInterface>
#include <QDBusMessage>
#include <QDBusPendingCall>
#include <QVariantMap>

namespace {
const QString kWatcherService = QStringLiteral("org.kde.StatusNotifierWatcher");
const QString kWatcherPath = QStringLiteral("/StatusNotifierWatcher");
const QString kItemIface = QStringLiteral("org.kde.StatusNotifierItem");
}

TrayBridge::TrayBridge(QObject *parent)
    : QObject(parent)
{
    auto bus = QDBusConnection::sessionBus();
    bus.connect(kWatcherService, kWatcherPath, kWatcherService,
                QStringLiteral("StatusNotifierItemRegistered"), this, SLOT(refresh()));
    bus.connect(kWatcherService, kWatcherPath, kWatcherService,
                QStringLiteral("StatusNotifierItemUnregistered"), this, SLOT(refresh()));
    refresh();
}

void TrayBridge::refresh()
{
    QVariantList list;
    QDBusInterface watcher(kWatcherService, kWatcherPath, kWatcherService, QDBusConnection::sessionBus());
    const QStringList registered = watcher.property("RegisteredStatusNotifierItems").toStringList();

    for (const QString &entry : registered) {
        // Formato: "servicio/ruta" o solo "servicio" (ruta por defecto).
        const int slash = entry.indexOf(QLatin1Char('/'));
        const QString service = slash < 0 ? entry : entry.left(slash);
        const QString path = slash < 0 ? QStringLiteral("/StatusNotifierItem") : entry.mid(slash);

        QDBusInterface item(service, path, kItemIface, QDBusConnection::sessionBus());
        if (!item.isValid())
            continue;
        // Passive = el elemento está oculto y no debe mostrarse.
        if (item.property("Status").toString() == QLatin1String("Passive"))
            continue;

        QVariantMap m;
        m.insert(QStringLiteral("service"), service);
        m.insert(QStringLiteral("path"), path);
        m.insert(QStringLiteral("iconName"), item.property("IconName").toString());
        m.insert(QStringLiteral("title"), item.property("Title").toString());
        list.append(m);
    }

    m_items = list;
    Q_EMIT itemsChanged();
}

void TrayBridge::activate(const QString &service, const QString &path, int x, int y)
{
    QDBusMessage msg = QDBusMessage::createMethodCall(service, path, kItemIface, QStringLiteral("Activate"));
    msg.setArguments({x, y});
    QDBusConnection::sessionBus().asyncCall(msg);
}

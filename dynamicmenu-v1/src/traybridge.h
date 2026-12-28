// TrayBridge: lee los elementos de la bandeja del sistema (StatusNotifier) por D-Bus
// y los expone a QML. SPDX-License-Identifier: GPL-2.0-or-later
#pragma once
#include <QObject>
#include <QVariantList>

class TrayBridge : public QObject
{
    Q_OBJECT
    Q_PROPERTY(QVariantList items READ items NOTIFY itemsChanged)
public:
    explicit TrayBridge(QObject *parent = nullptr);
    QVariantList items() const { return m_items; }

    // Pide al elemento que muestre su menú o se active, en la posición indicada.
    Q_INVOKABLE void activate(const QString &service, const QString &path, int x, int y);

Q_SIGNALS:
    void itemsChanged();

private Q_SLOTS:
    void refresh();

private:
    QVariantList m_items;
};

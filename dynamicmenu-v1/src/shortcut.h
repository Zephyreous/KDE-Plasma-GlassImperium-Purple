// Shortcut: atajo global (tecla Windows) que abre el lanzador. Usa KGlobalAccel.
// SPDX-License-Identifier: GPL-2.0-or-later
#pragma once
#include <QObject>

class Shortcut : public QObject
{
    Q_OBJECT
public:
    explicit Shortcut(QObject *parent = nullptr);

Q_SIGNALS:
    void activated();
};

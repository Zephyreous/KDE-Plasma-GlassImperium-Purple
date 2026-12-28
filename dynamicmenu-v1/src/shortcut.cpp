// SPDX-License-Identifier: GPL-2.0-or-later
#include "shortcut.h"
#include <KGlobalAccel>
#include <QAction>
#include <QKeySequence>

Shortcut::Shortcut(QObject *parent)
    : QObject(parent)
{
    auto *action = new QAction(QStringLiteral("Abrir lanzador"), this);
    action->setObjectName(QStringLiteral("dynamicmenu-launcher"));
    KGlobalAccel::setGlobalShortcut(action, QKeySequence(Qt::Key_Meta));
    connect(action, &QAction::triggered, this, &Shortcut::activated);
}

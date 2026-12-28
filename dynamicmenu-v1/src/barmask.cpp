// SPDX-License-Identifier: GPL-2.0-or-later
#include "barmask.h"
#include <QRegion>
#include <QWindow>

void BarMask::apply(QObject *window, int x, int y, int width, int height)
{
    if (auto *w = qobject_cast<QWindow *>(window))
        w->setMask(QRegion(x, y, width, height));
}

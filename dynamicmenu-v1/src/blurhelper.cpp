// SPDX-License-Identifier: GPL-2.0-or-later
#include "blurhelper.h"
#include <QWindow>
#include <KWindowEffects>
#include <QPainterPath>
#include <QPolygon>
#include <QRegion>

// El desenfoque de KWin es rectangular por defecto: se recorta a un rectángulo redondeado
// del mismo radio que el cristal, para que las esquinas no sobresalgan.
void BlurHelper::enableBlur(QObject *window, bool on, double radius)
{
    auto *w = qobject_cast<QWindow *>(window);
    if (!w)
        return;
    QRegion region;
    if (on && radius > 0) {
        QPainterPath path;
        path.addRoundedRect(QRectF(0, 0, w->width(), w->height()), radius, radius);
        region = QRegion(path.toFillPolygon().toPolygon());
    }
    KWindowEffects::enableBlurBehind(w, on, region);
}

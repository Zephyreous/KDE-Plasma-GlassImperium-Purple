#include "glassbutton.h"

#include <QPainter>
#include <QPainterPath>
#include <QPen>
#include <QtMath>
#include <QVariantAnimation>
#include <QEasingCurve>

using KDecoration3::DecorationButtonType;

GlassButton::GlassButton(DecorationButtonType type, KDecoration3::Decoration *decoration, QObject *parent)
    : KDecoration3::DecorationButton(type, decoration, parent)
    , m_animation(new QVariantAnimation(this))
{
    // Transición suave del hover, igual que la decoración Breeze (sin tocar la paleta).
    m_animation->setStartValue(0.0);
    m_animation->setEndValue(1.0);
    m_animation->setDuration(160);
    m_animation->setEasingCurve(QEasingCurve::InOutQuad);
    connect(m_animation, &QVariantAnimation::valueChanged, this, [this]() { update(); });
    connect(this, &KDecoration3::DecorationButton::hoveredChanged, this, &GlassButton::updateAnimationState);
}

void GlassButton::updateAnimationState(bool hovered)
{
    m_animation->setDirection(hovered ? QAbstractAnimation::Forward : QAbstractAnimation::Backward);
    if (m_animation->state() != QAbstractAnimation::Running) {
        m_animation->start();
    }
}

GlassButton *GlassButton::create(DecorationButtonType type, KDecoration3::Decoration *decoration, QObject *parent)
{
    return new GlassButton(type, decoration, parent);
}

void GlassButton::paint(QPainter *painter, const QRectF &repaintArea)
{
    Q_UNUSED(repaintArea)
    painter->save();
    painter->setRenderHint(QPainter::Antialiasing);

    const QRectF r = geometry();
    const QPointF c = r.center();
    const qreal radius = qMin(r.width(), r.height()) / 2.0 - 0.5;

    // Cristal oscuro; el hover interpola hacia el tinte morado y la pulsación fija su color.
    const qreal k = m_animation->currentValue().toReal();
    auto mix = [k](const QColor &a, const QColor &b) {
        return QColor(qRound(a.red() + (b.red() - a.red()) * k),
                      qRound(a.green() + (b.green() - a.green()) * k),
                      qRound(a.blue() + (b.blue() - a.blue()) * k),
                      qRound(a.alpha() + (b.alpha() - a.alpha()) * k));
    };
    const QColor baseFill(0x04, 0x06, 0x07, 170), hoverFill(0x5B, 0x2A, 0x62, 180);
    const QColor baseRim(0xE3, 0xD9, 0xFC, 90), hoverRim(0xBF, 0x40, 0xFA, 210);
    QColor fill = mix(baseFill, hoverFill);
    QColor rim = mix(baseRim, hoverRim);
    if (isPressed()) {
        fill = QColor(0x49, 0x28, 0xC2, 210);
        rim = QColor(0xBF, 0x40, 0xFA, 220);
    }
    painter->setPen(QPen(rim, 1.0));
    painter->setBrush(fill);
    painter->drawEllipse(c, radius, radius);

    // Glifos animados con k (0 en reposo, 1 con hover). Al soltar, k vuelve a 0 y todo recorre el camino inverso.
    auto lerpR = [](qreal a, qreal b, qreal u) { return a + (b - a) * u; };
    const QColor glyph(0xE3, 0xD9, 0xFC);
    painter->setPen(QPen(glyph, 1.4, Qt::SolidLine, Qt::RoundCap, Qt::RoundJoin));
    painter->setBrush(Qt::NoBrush);
    const qreal s = radius * 0.45;

    switch (type()) {
    case DecorationButtonType::Minimize: {
        // Línea que se dobla en una flecha hacia abajo.
        const qreal yl = c.y() + s * 0.6;
        const qreal tip = yl + s * 0.7 * k;
        const qreal ends = yl - s * 0.5 * k;
        QPainterPath p;
        p.moveTo(c.x() - s, ends);
        p.lineTo(c.x(), tip);
        p.lineTo(c.x() + s, ends);
        painter->drawPath(p);
        QPainterPath shaft;
        shaft.moveTo(c.x(), tip - s * 0.9 * k);
        shaft.lineTo(c.x(), tip);
        painter->drawPath(shaft);
        break;
    }
    case DecorationButtonType::Maximize: {
        // Círculo que se aprieta a un punto, estalla y se convierte en cuadrado; al soltar vuelve a círculo.
        const qreal t1 = qMin(k / 0.4, 1.0);
        const qreal t2 = qMax((k - 0.4) / 0.6, 0.0);
        if (t2 <= 0.0) {
            const qreal rr = lerpR(s, s * 0.22, t1);
            painter->drawEllipse(c, rr, rr);
        } else {
            const qreal half = lerpR(s * 0.22, s, t2);
            const qreal corner = qMax(1.0, half * (1.0 - t2));
            painter->drawRoundedRect(QRectF(c.x() - half, c.y() - half, 2 * half, 2 * half), corner, corner);
        }
        break;
    }
    case DecorationButtonType::Close: {
        // La X se estira y el círculo se agrieta; las grietas se cierran al soltar.
        const qreal e = s * (1.0 + 0.25 * k);
        painter->drawLine(QPointF(c.x() - e, c.y() - e), QPointF(c.x() + e, c.y() + e));
        painter->drawLine(QPointF(c.x() + e, c.y() - e), QPointF(c.x() - e, c.y() + e));
        if (k > 0.001) {
            QColor crack(0xE3, 0xD9, 0xFC);
            crack.setAlphaF(0.85 * k);
            painter->setPen(QPen(crack, 0.9, Qt::SolidLine, Qt::RoundCap, Qt::RoundJoin));
            const qreal angles[4] = {35.0, 130.0, 225.0, 320.0};
            for (qreal deg : angles) {
                const qreal a = qDegreesToRadians(deg);
                const QPointF dir(qCos(a), -qSin(a));
                const QPointF perp(-dir.y(), dir.x());
                const qreal len = radius * 0.9 * k;
                QPainterPath path;
                path.moveTo(c + dir * radius);
                for (int i = 1; i <= 3; ++i) {
                    const qreal d = radius - len * i / 3.0;
                    const qreal jig = ((i % 2) ? 1.0 : -1.0) * radius * 0.12 * k;
                    path.lineTo(c + dir * d + perp * jig);
                }
                painter->drawPath(path);
            }
        }
        break;
    }
    case DecorationButtonType::Menu: {
        // Hamburguesa de 3 líneas que se transforma en un círculo formado por 3 líneas que giran; al soltar se comprimen de vuelta.
        const qreal rc = s * 0.8;
        for (int i = 0; i < 3; ++i) {
            const qreal ang = qDegreesToRadians(-90.0 + 120.0 * i + 120.0 * k);
            const QPointF ring = c + QPointF(qCos(ang), qSin(ang)) * rc;
            const QPointF rest(c.x(), c.y() + (i - 1) * s * 0.6);
            const QPointF center(lerpR(rest.x(), ring.x(), k), lerpR(rest.y(), ring.y(), k));
            const qreal theta = qDegreesToRadians(lerpR(0.0, (ang * 180.0 / M_PI) + 90.0, k));
            const qreal half = lerpR(s, s * 0.55, k);
            const QPointF dir(qCos(theta), qSin(theta));
            painter->drawLine(center - dir * half, center + dir * half);
        }
        break;
    }
    default:
        break;
    }
    painter->restore();
}

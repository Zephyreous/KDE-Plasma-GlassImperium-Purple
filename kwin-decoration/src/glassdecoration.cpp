#include "glassdecoration.h"
#include "glassbutton.h"

#include <KDecoration3/DecoratedWindow>
#include <KDecoration3/DecorationSettings>

#include <KPluginFactory>

#include <QPainter>
#include <QLinearGradient>

namespace {
constexpr int kTitleHeight = 36;   // altura de la barra de título
constexpr int kBorder = 4;         // borde lateral e inferior
constexpr int kButtonSize = 24;
constexpr int kButtonSpacing = 6;
constexpr int kEdgePadding = 8;
}

GlassDecoration::GlassDecoration(QObject *parent, const QVariantList &args)
    : KDecoration3::Decoration(parent, args)
{
}

bool GlassDecoration::init()
{
    m_leftButtons = new KDecoration3::DecorationButtonGroup(KDecoration3::DecorationButtonGroup::Position::Left, this, &GlassButton::create);
    m_rightButtons = new KDecoration3::DecorationButtonGroup(KDecoration3::DecorationButtonGroup::Position::Right, this, &GlassButton::create);

    m_leftButtons->setSpacing(kButtonSpacing);
    m_rightButtons->setSpacing(kButtonSpacing);

    // GlassButton::create ya registra cada botón en su grupo: no añadirlos otra vez.
    for (const auto type : settings()->decorationButtonsLeft()) {
        auto *b = GlassButton::create(type, this, m_leftButtons);
        b->setGeometry(QRectF(0, 0, kButtonSize, kButtonSize));
    }
    for (const auto type : settings()->decorationButtonsRight()) {
        auto *b = GlassButton::create(type, this, m_rightButtons);
        b->setGeometry(QRectF(0, 0, kButtonSize, kButtonSize));
    }

    const auto w = window();
    if (!w) {
        return false;
    }
    connect(w, &KDecoration3::DecoratedWindow::widthChanged, this, &GlassDecoration::updateLayout);
    connect(w, &KDecoration3::DecoratedWindow::heightChanged, this, &GlassDecoration::updateLayout);
    connect(w, &KDecoration3::DecoratedWindow::captionChanged, this, [this]() { update(); });
    connect(w, &KDecoration3::DecoratedWindow::activeChanged, this, [this]() { update(); });

    updateLayout();
    return true;
}

void GlassDecoration::updateLayout()
{
    const qreal w = size().width();
    setBorders(QMarginsF(kBorder, kTitleHeight, kBorder, kBorder));
    setTitleBar(QRectF(0, 0, w, kTitleHeight));

    layoutButtons(w);
    update();
}

void GlassDecoration::layoutButtons(qreal w)
{
    // Como Breeze: fijar tamaño de cada botón, forzar reordenado con setSpacing y luego posicionar el grupo.
    for (auto *b : m_leftButtons->buttons()) {
        b->setGeometry(QRectF(0, 0, kButtonSize, kButtonSize));
    }
    for (auto *b : m_rightButtons->buttons()) {
        b->setGeometry(QRectF(0, 0, kButtonSize, kButtonSize));
    }
    m_leftButtons->setSpacing(kButtonSpacing);
    m_rightButtons->setSpacing(kButtonSpacing);

    const qreal y = (kTitleHeight - kButtonSize) / 2.0;
    m_leftButtons->setPos(QPointF(kEdgePadding, y));

    const int n = m_rightButtons->buttons().size();
    const qreal rightWidth = n > 0 ? n * kButtonSize + (n - 1) * kButtonSpacing : 0;
    m_rightButtons->setPos(QPointF(w - kEdgePadding - rightWidth, y));
}

void GlassDecoration::paint(QPainter *painter, const QRectF &repaintArea)
{
    Q_UNUSED(repaintArea)
    const auto c = window();
    if (!c) {
        return;
    }

    painter->save();
    painter->setRenderHint(QPainter::Antialiasing);

    // Barra de título: cristal oscuro con brillo superior y borde de luz.
    const QRectF tb = titleBar();
    QLinearGradient glass(tb.topLeft(), tb.bottomLeft());
    glass.setColorAt(0.0, QColor(0xE3, 0xD9, 0xFC, c->isActive() ? 48 : 24));
    glass.setColorAt(0.45, QColor(0x5B, 0x2A, 0x62, c->isActive() ? 110 : 80));
    glass.setColorAt(1.0, QColor(0x04, 0x06, 0x07, c->isActive() ? 180 : 150));
    painter->fillRect(tb, glass);

    painter->setPen(QColor(0xE3, 0xD9, 0xFC, c->isActive() ? 90 : 40));
    painter->drawLine(QPointF(tb.left(), tb.top() + 0.5), QPointF(tb.right(), tb.top() + 0.5));

    // Laterales e inferior: cristal plano y oscuro.
    const QRectF body = rect();
    const QColor side(0x04, 0x06, 0x07, c->isActive() ? 170 : 130);
    painter->fillRect(QRectF(body.left(), tb.bottom(), kBorder, body.height() - tb.height()), side);
    painter->fillRect(QRectF(body.right() - kBorder + 1, tb.bottom(), kBorder, body.height() - tb.height()), side);
    painter->fillRect(QRectF(body.left(), body.bottom() - kBorder + 1, body.width(), kBorder), side);

    // Título centrado entre los grupos de botones.
    painter->setPen(c->isActive() ? QColor(0xE3, 0xD9, 0xFC) : QColor(0x7D, 0x73, 0x94));
    painter->setFont(settings()->font());
    painter->drawText(tb, Qt::AlignCenter, c->caption());

    // KDecoration3 no pinta los botones por sí solo: los pinta la decoración.

    // Como Breeze: los grupos pintan sus botones en su posición.
    m_leftButtons->paint(painter, repaintArea);
    m_rightButtons->paint(painter, repaintArea);

    painter->restore();
}

K_PLUGIN_FACTORY_WITH_JSON(GlassDecorationFactory, "glassimperium.json", registerPlugin<GlassDecoration>();)

#include "glassdecoration.moc"

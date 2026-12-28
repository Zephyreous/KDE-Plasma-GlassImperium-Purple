#pragma once

#include <KDecoration3/DecorationButton>

class QVariantAnimation;

class GlassButton : public KDecoration3::DecorationButton
{
    Q_OBJECT

public:
    GlassButton(KDecoration3::DecorationButtonType type, KDecoration3::Decoration *decoration, QObject *parent = nullptr);

    static GlassButton *create(KDecoration3::DecorationButtonType type, KDecoration3::Decoration *decoration, QObject *parent);

    void paint(QPainter *painter, const QRectF &repaintArea) override;

private:
    void updateAnimationState(bool hovered);

    QVariantAnimation *m_animation;
};

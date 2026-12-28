#pragma once

#include <KDecoration3/Decoration>
#include <KDecoration3/DecorationButtonGroup>

#include <QPointer>
#include <QVariantList>

class GlassDecoration : public KDecoration3::Decoration
{
    Q_OBJECT

public:
    explicit GlassDecoration(QObject *parent = nullptr, const QVariantList &args = QVariantList());

    bool init() override;
    void paint(QPainter *painter, const QRectF &repaintArea) override;

private:
    void updateLayout();
    void layoutButtons(qreal width);

    KDecoration3::DecorationButtonGroup *m_leftButtons = nullptr;
    KDecoration3::DecorationButtonGroup *m_rightButtons = nullptr;
};

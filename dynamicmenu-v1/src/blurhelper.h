// BlurHelper: pide a KWin que desenfoque lo que hay detrás de una ventana (efecto cristal real).
// SPDX-License-Identifier: GPL-2.0-or-later
#pragma once
#include <QObject>

class BlurHelper : public QObject
{
    Q_OBJECT
public:
    explicit BlurHelper(QObject *parent = nullptr) : QObject(parent) {}
    // radius: radio de las esquinas del cristal (0 = rectángulo completo).
    Q_INVOKABLE void enableBlur(QObject *window, bool on, double radius);
};

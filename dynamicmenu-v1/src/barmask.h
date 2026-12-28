// BarMask: limita la zona que recibe el ratón de la ventana de la barra a la píldora.
// El resto de la ventana (transparente) deja pasar los clics a lo que hay debajo.
// SPDX-License-Identifier: GPL-2.0-or-later
#pragma once
#include <QObject>

class BarMask : public QObject
{
    Q_OBJECT
public:
    explicit BarMask(QObject *parent = nullptr) : QObject(parent) {}
    Q_INVOKABLE void apply(QObject *window, int x, int y, int width, int height);
};

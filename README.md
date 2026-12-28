# KDE Plasma - Purple Liquid Glassmorphism "Imperium"

Tema oscuro con cristal y paleta morada para KDE Plasma: esquema de color y estilo Kvantum.

## Contenido
- `colors/GlassImperium-Purple.colors`: esquema de color de KDE.
- `kvantum/GlassImperium/`: estilo Kvantum (transparencias y bordes para apps Qt/KDE).
- `plasma/GlassImperium/`: estilo de Plasma (`metadata.json`, `colors`, `plasmarc`). Los SVG se toman del tema `default` de Plasma.

## Instalación rápida

```bash
git clone https://github.com/Zephyreous/KDE-Plasma-Purple-Liquid-Glassmorphism-Imperium.git
cd KDE-Plasma-Purple-Liquid-Glassmorphism-Imperium
./install.sh
```

`install.sh` instala, sin sudo: el esquema de color, el tema de Plasma, Kvantum, el tema Aurorae,
el fondo animado (Liquid Ribbon) y DynamicMenu (barra y lanzador, compilada en tu usuario y con
arranque automático). Antes de reemplazar un archivo, guarda una copia `*.bak-FECHA`.

Opciones:
- `--with-decoration`: compila e instala la decoración de ventanas de KWin (pide sudo; necesita los paquetes de desarrollo de KDecoration3).
- `--no-dynamicmenu`: no compila la barra.
- `--no-apply`: solo copia los archivos, sin cambiar el escritorio en marcha.

Requisitos en Fedora (KDE Plasma 6): `sudo dnf install cmake kvantum` y los paquetes de desarrollo de
Qt 6 (Quick, Qml, DBus, Multimedia), KF6 GlobalAccel, KF6 WindowSystem y LayerShellQt.

Pasos manuales después: elige el fondo "Liquid Ribbon" en la configuración del escritorio, y quita o
reemplaza el panel de Plasma, porque DynamicMenu hace de barra.

## Paleta
| Nombre | HEX |
|---|---|
| Black | #040607 |
| Velvet Purple | #5B2A62 |
| Ultrasonic Blue | #4928C2 |
| Hyper Magenta | #BF40FA |
| Periwinkle | #E3D9FC |

## Créditos
El estilo Kvantum parte del tema `KvDark` incluido con Kvantum.

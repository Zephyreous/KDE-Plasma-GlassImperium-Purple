#!/usr/bin/env bash
# GlassImperium "Emperium UI" + DynamicMenu: instalador para el usuario actual (sin sudo, salvo --with-decoration).
#
#   ./install.sh                  instala el tema, el fondo animado y DynamicMenu, y los aplica
#   ./install.sh --with-decoration  además compila y instala la decoración de ventanas de KWin (pide sudo)
#   ./install.sh --no-dynamicmenu   no compila la barra DynamicMenu
#   ./install.sh --no-apply         solo copia los archivos; no cambia el escritorio en marcha
#
# Antes de sobrescribir un archivo de configuración, se guarda una copia con la fecha (*.bak-AAAAMMDD-HHMMSS).
set -euo pipefail

ROOT="$(cd "$(dirname "$(readlink -f "$0")")" && pwd)"
STAMP="$(date +%Y%m%d-%H%M%S)"
CACHE="${XDG_CACHE_HOME:-$HOME/.cache}/glassimperium"
DATA="${XDG_DATA_HOME:-$HOME/.local/share}"
CONF="${XDG_CONFIG_HOME:-$HOME/.config}"
PREFIX="$HOME/.local"

WITH_DECORATION=0
WITH_DYNAMICMENU=1
APPLY=1
for arg in "$@"; do
    case "$arg" in
        --with-decoration) WITH_DECORATION=1 ;;
        --no-dynamicmenu) WITH_DYNAMICMENU=0 ;;
        --no-apply) APPLY=0 ;;
        -h|--help) sed -n '2,10p' "$0"; exit 0 ;;
        *) echo "Opción desconocida: $arg" >&2; exit 2 ;;
    esac
done

say() { printf '\n\033[1;35m==>\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m!\033[0m %s\n' "$*" >&2; }

# Copia un archivo; si el destino existe y es distinto, lo respalda antes.
install_file() {
    local src="$1" dst="$2"
    mkdir -p "$(dirname "$dst")"
    if [ -e "$dst" ] && ! cmp -s "$src" "$dst"; then
        cp -p "$dst" "$dst.bak-$STAMP"
    fi
    cp "$src" "$dst"
}

# Copia una carpeta entera (un tema o un paquete), reemplazando la versión anterior con respaldo.
install_dir() {
    local src="$1" dst="$2"
    if [ -e "$dst" ]; then
        rm -rf "$dst.bak-$STAMP"
        mv "$dst" "$dst.bak-$STAMP"
    fi
    mkdir -p "$(dirname "$dst")"
    cp -r "$src" "$dst"
}

# Escribe en un archivo el texto que llega por la entrada estándar (con respaldo si cambia).
install_text() {
    local dst="$1" tmp
    mkdir -p "$CACHE"
    tmp="$(mktemp "$CACHE/text.XXXXXX")"
    cat > "$tmp"
    install_file "$tmp" "$dst"
    rm -f "$tmp"
}

have() { command -v "$1" >/dev/null 2>&1; }

say "Comprobando herramientas"
have kreadconfig6 || warn "No está kreadconfig6 (paquete plasma-desktop/kconfig de KDE 6). Sin él no se puede activar la decoración."
have plasma-apply-colorscheme || warn "No está plasma-apply-colorscheme: el esquema de color no se aplicará solo."
have kvantummanager || warn "Kvantum no está instalado. En Fedora: sudo dnf install kvantum"

say "Esquema de color"
install_file "$ROOT/colors/GlassImperium-Purple.colors" "$DATA/color-schemes/GlassImperium-Purple.colors"

say "Tema de Plasma (escritorio y paneles)"
install_dir "$ROOT/plasma/GlassImperium" "$DATA/plasma/desktoptheme/GlassImperium"

say "Kvantum (apps Qt/KDE)"
install_dir "$ROOT/kvantum/GlassImperium" "$CONF/Kvantum/GlassImperium"
install_text "$CONF/Kvantum/kvantum.kvconfig" <<'EOF'
[General]
theme=GlassImperium
EOF

say "Aurorae (decoración alternativa)"
install_dir "$ROOT/aurorae/GlassImperium" "$DATA/aurorae/themes/GlassImperium"

say "Fondo animado (Liquid Ribbon)"
install_dir "$ROOT/plasma/wallpapers/org.glassimperium.liquidribbon" "$DATA/plasma/wallpapers/org.glassimperium.liquidribbon"

if [ "$WITH_DYNAMICMENU" -eq 1 ]; then
    say "DynamicMenu (barra y lanzador)"
    if ! have cmake; then
        warn "Falta cmake; se omite DynamicMenu. Instala cmake y las dependencias de Qt 6 / KDE 6 (Quick, DBus, Qml, KF6 GlobalAccel, KF6 WindowSystem, LayerShellQt)."
    else
        cmake -S "$ROOT/dynamicmenu-v1" -B "$CACHE/dynamicmenu-build" \
            -DCMAKE_INSTALL_PREFIX="$PREFIX" -DCMAKE_BUILD_TYPE=RelWithDebInfo
        cmake --build "$CACHE/dynamicmenu-build" -j"$(nproc)"
        cmake --install "$CACHE/dynamicmenu-build"
        # Arranque automático con la sesión (reemplaza al panel de Plasma).
        install_text "$CONF/autostart/dynamicmenu.desktop" <<EOF
[Desktop Entry]
Type=Application
Name=DynamicMenu
Comment=Barra de tareas independiente (reemplaza el panel de Plasma)
Exec=$PREFIX/bin/dynamicmenu
X-GNOME-Autostart-enabled=true
EOF
    fi
fi

if [ "$WITH_DECORATION" -eq 1 ]; then
    say "Decoración de ventanas de KWin (requiere sudo y KDecoration3 de desarrollo)"
    cmake -S "$ROOT/kwin-decoration" -B "$CACHE/decoration-build" -DCMAKE_INSTALL_PREFIX=/usr
    cmake --build "$CACHE/decoration-build" -j"$(nproc)"
    PLUGINS="$(qmake6 -query QT_INSTALL_PLUGINS 2>/dev/null || echo /usr/lib64/qt6/plugins)"
    sudo install -Dm755 "$CACHE/decoration-build/bin/org.kde.glassimperium.so" \
        "$PLUGINS/org.kde.kdecoration3/org.kde.glassimperium.so"
    if have kwriteconfig6; then
        kwriteconfig6 --file kwinrc --group org.kde.kdecoration2 --key library org.kde.glassimperium
        busctl --user call org.kde.KWin /KWin org.kde.KWin reconfigure >/dev/null 2>&1 || true
    fi
fi

if [ "$APPLY" -eq 1 ]; then
    say "Aplicando el tema en esta sesión"
    have plasma-apply-colorscheme && plasma-apply-colorscheme GlassImperium-Purple || warn "No se pudo aplicar el esquema de color."
    have plasma-apply-desktoptheme && plasma-apply-desktoptheme GlassImperium || warn "No se pudo aplicar el tema de Plasma."
    if [ "$WITH_DYNAMICMENU" -eq 1 ] && [ -x "$PREFIX/bin/dynamicmenu" ]; then
        pkill -x dynamicmenu 2>/dev/null || true
        sleep 1
        QT_PLUGIN_PATH="$PREFIX/lib64/plugins" nohup "$PREFIX/bin/dynamicmenu" >/dev/null 2>&1 &
    fi
fi

say "Listo"
cat <<EOF
Pasos manuales (no se pueden automatizar de forma segura):
  - Fondo: clic derecho en el escritorio > Configurar escritorio y fondo > "Liquid Ribbon".
  - Kvantum: abre kvantummanager y elige GlassImperium si no se activó.
  - Si el panel de Plasma sigue abajo, quítalo o reemplázalo: DynamicMenu ya hace de barra.
  - Animaciones de DynamicMenu: $ROOT/dynamicmenu-v1/tools/change-animations
  - Respaldos de los archivos reemplazados: *.bak-$STAMP junto a cada uno.
EOF

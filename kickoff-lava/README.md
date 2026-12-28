# Kickoff con lava (launcher)

Fondo animado para el menú de Kickoff: blobs de la paleta (magenta, ultrasónico, velvet) difuminados con `MultiEffect` y en movimiento lento.

- `lava.patch`: cambio sobre `applets/kickoff/FullRepresentation.qml` de plasma-desktop v6.8.4 (GPL-2.0-or-later).
- `FullRepresentation.qml`: archivo ya modificado.

## Compilar
1. Clonar plasma-desktop en el tag v6.8.4 y aplicar el parche.
2. Compilar solo el applet: `cmake --build . --target org.kde.plasma.kickoff`.
3. Copiar el `.so` a `~/.local/lib64/plugins/plasma/applets/`.
4. `QT_PLUGIN_PATH=~/.local/lib64/plugins` en `~/.config/environment.d/` para que Plasma lo cargue (ver `10-kickoff-lava.conf`).

Para volver al original: borrar el `.so` de `~/.local` y el archivo de `environment.d`, y reiniciar sesión.

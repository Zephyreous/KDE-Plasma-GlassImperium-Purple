# GlassImperium - decoración nativa para KWin

Plugin de decoración de ventanas (KDecoration3) que dibuja la barra de título con
`QPainter`, sin SVG repetidos, así que no hay costuras de mosaico.

## Compilar
```bash
cmake -S kwin-decoration -B build -DCMAKE_INSTALL_PREFIX=/usr
cmake --build build
```

## Instalar (requiere permisos de administrador)
```bash
sudo install -Dm755 build/bin/org.kde.glassimperium.so \
    /usr/lib64/qt6/plugins/org.kde.kdecoration3/org.kde.glassimperium.so
```

## Activar
```bash
kwriteconfig6 --file kwinrc --group org.kde.kdecoration2 --key library org.kde.glassimperium
busctl --user call org.kde.KWin /KWin org.kde.KWin reconfigure
```

Para volver a Aurorae: `--key library org.kde.kwin.aurorae` y `--key theme __aurorae__svg__GlassImperium`.

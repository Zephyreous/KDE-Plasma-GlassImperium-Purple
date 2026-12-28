# DynamicMenu v1

**Estado: v1 terminada** (último commit de la v1: `aa79945`, v1.1.3). Probada por el usuario en pantalla.

Barra de tareas independiente de Plasma. Es un proceso propio que se ancla al borde inferior con
wlr-layer-shell (LayerShellQt) y reserva su espacio, así que no depende del panel de Plasma.

## Qué hace hoy (v1.0)
- Muestra las apps ancladas y las abiertas (punto blanco en las abiertas).
- Clic: activa la app, o la minimiza si ya está activa. Clic medio: nueva ventana.
- Clic derecho: menú con Nueva ventana, Anclar/Desanclar y Cerrar ventana.
- Arrastrar una app anclada la reordena (usa el modelo de tareas, orden manual).
- Hora, batería con porcentaje e iconos de Wi-Fi, volumen y Bluetooth, todos del mismo tamaño que las apps.
  Al pulsar cada icono se abre su módulo de configuración de Plasma.
- Botón de bandeja: lista los elementos StatusNotifier que se registren.
- Animaciones: tiempos en `animations.json`.

## Lanzador (v1.1)
- Tecla Windows (atajo global con KGlobalAccel) o clic en la píldora: abre el lanzador sobre la barra.
- Lista las apps de los archivos .desktop del sistema (nombre en español cuando existe), con buscador.
- Fondo de lava de la paleta, como en el menú de Kickoff anterior (`kickoff-lava/`).
- Columna de categorías como en Plasma, en inglés: Favorites, Frequently Used, Recently Used, All y las categorías XDG con apps (Internet, Office, Graphics, Multimedia, Development, Games, Utilities, System, Settings).
- Favoritos, recientes y usados con frecuencia se guardan en la configuración propia de la barra (`GlassImperium/dynamicmenu`), no en la de Plasma.
- Clic derecho en una app: añadir o quitar de favoritos. Las favoritas muestran una estrella.
- Enter lanza la primera coincidencia; Escape o clic fuera lo cierran.
- Tecla Windows, clic en la píldora y apertura del lanzador: probados por el usuario.

## Pendiente para v2 (no es parte de la v1)
- Agrupación de ventanas por aplicación.
- Vistas previas al pasar el cursor.
- Bandeja nativa completa (portapapeles, multimedia) y badges/progreso.
- Reproducir en la barra los widgets nativos de Plasma (volumen, red, Bluetooth, batería) con su menú completo.
- Pendiente sin causa confirmada: congelamiento al dejar la laptop inactiva (el atenuado de pantalla quedó desactivado como prueba).

## Compilar, instalar y ajustar
    cd dynamicmenu-v1 && cmake -B build -DCMAKE_INSTALL_PREFIX=$HOME/.local && cmake --build build && cmake --install build
    change-animations      # edita animations.json y aplica los cambios

Arranque: `~/.config/autostart/dynamicmenu.desktop` ejecuta `~/.local/bin/dynamicmenu`.

## Historial
Las versiones anteriores (v0.x y v1.x del applet dentro del panel) se borraron de la carpeta de trabajo.
Están en el historial de git y en la copia local `backup-pre-v1-rewrite/` de la carpeta UI.

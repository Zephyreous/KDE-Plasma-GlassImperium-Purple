// Generado por tools/apply-animations.py desde animations.json. No editar a mano.
.pragma library

// Duración de la animación con que aparecen las apps al expandir la píldora (ancho y opacidad).
var appsRevealMs = 360;

// Duración con que las apps desaparecen al contraer la píldora (ancho y opacidad).
var appsHideMs = 240;

// Espera tras expandir la píldora antes de empezar a mostrar las apps. No es la duración de la animación.
var appsRevealDelayMs = 160;

// Espera tras expandir antes de mostrar los iconos de sistema (Wi-Fi, volumen, Bluetooth). No es la duración.
var statusRevealDelayMs = 220;

// Duración con que la píldora cambia de ancho al expandirse o contraerse.
var pillWidthMs = 300;

// Duración con que aparecen o desaparecen los iconos de sistema (ancho y opacidad).
var statusFadeMs = 360;

// Duración del efecto magnético: el icono crece al pasar el cursor y vuelve a su tamaño al salir.
var scaleMs = 180;

// Duración con que una app soltada se desliza hasta su nuevo lugar.
var dragReleaseMs = 240;

// Duración con que las demás apps se desplazan para dejar hueco al reordenar.
var reflowMs = 140;

// Tiempo mínimo entre dos reordenamientos mientras arrastras. Evita que una app salte varias posiciones de golpe.
var reorderLockMs = 300;

// Duración con que cambia el color del borde de la píldora al expandirse.
var borderFadeMs = 200;

// Duración de la animación de minimizar (Magic Lamp de KWin). Se aplica con --kwin.
var minimizeMs = 80;

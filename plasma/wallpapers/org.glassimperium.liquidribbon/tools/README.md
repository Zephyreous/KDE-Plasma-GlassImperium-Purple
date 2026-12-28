# Regenerar el video del fondo

    python3 tools/render_ribbon.py /ruta/a/frames      # 360 cuadros 1920x1080 en paralelo
    ffmpeg -framerate 30 -i /ruta/a/frames/f%04d.png -c:v libvpx-vp9 -b:v 0 -crf 34 \
        -deadline good -cpu-used 4 -row-mt 1 -pix_fmt yuv420p ../contents/ui/ribbon_loop.webm

El bucle es sin costuras: la fase vuelve a 0 en el cuadro 360.

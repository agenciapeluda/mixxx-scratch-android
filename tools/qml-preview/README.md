# Vista previa de la interfaz QML sin compilar la app

Renderiza pantallas de `res/qml` en una ventana virtual (PySide6), con un módulo `Mixxx` falso
(controles en 0, sin audio ni biblioteca). Sirve para ver maquetación, tamaños y desbordes antes de
gastar un build. Las ondas son un dibujo de relleno.

    pip install PySide6-Essentials
    tools/qml-preview/setup.sh          # copia res/qml a /tmp/qmlcopy y pone los dobles
    python3 tools/qml-preview/render.py /ruta/prueba.qml salida.png [x,y ...]

`x,y` son toques simulados antes de la captura. La prueba es un `ApplicationWindow` que usa
`import "file:///tmp/qmlcopy/Cutlab"`. Tamaños de referencia: 892x412 (horizontal), 412x892 (vertical).

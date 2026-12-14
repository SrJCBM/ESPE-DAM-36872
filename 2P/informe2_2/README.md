# Control de inventario

Opción 6 del Informe 2.2 de Aplicaciones Móviles. El proyecto se creó en Android Studio con la plantilla **Empty Views Activity**, Java y XML.

El widget muestra las existencias de un cuaderno A5. Los botones **+1** y **−1** ajustan la cantidad desde la pantalla de inicio, con un mínimo de cero. La aplicación y el widget comparten el valor guardado en el dispositivo.

## Capturas en Android 14

<table>
  <thead>
    <tr>
      <th>Dos unidades agregadas</th>
      <th>Límite inferior</th>
      <th>Stock recuperado</th>
    </tr>
  </thead>
  <tbody>
    <tr>
      <td><img src="docs/capturas/widget-dos.png" width="230" alt="Widget en la pantalla de inicio con dos unidades de Cuaderno A5"></td>
      <td><img src="docs/capturas/widget-cero.png" width="230" alt="Widget con cero unidades tras pulsar −1 con el stock en cero"></td>
      <td><img src="docs/capturas/app-persistida.png" width="230" alt="Aplicación reabierta con una unidad guardada"></td>
    </tr>
  </tbody>
</table>

## Probar el widget

1. Abre esta carpeta en Android Studio y ejecuta el módulo `app`.
2. Pulsa **Añadir widget** en la aplicación y confirma en el lanzador.
3. Pulsa **+1** o **−1** desde la pantalla de inicio. Abre la aplicación para comprobar que muestra la misma cantidad.

En el emulador se verificaron la colocación del widget, el incremento, el decremento, el límite de cero, la persistencia al reabrir la aplicación y la sincronización con el widget.

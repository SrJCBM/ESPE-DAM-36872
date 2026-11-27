# RutaCampus · Guía de prueba e informe

## Instalar en un teléfono Android

1. Recibe **RutaCampus.apk** por el medio que use el equipo y descárgalo. Necesitas un teléfono con Android 6.0 o posterior y GPS. La app es nativa de Android.
2. Abre el APK desde **Archivos** o **Descargas**. Si aparece un bloqueo, Android ofrece entrar a **Ajustes** para permitir instalaciones desde esa aplicación. En Android 8 o posterior el permiso se concede al navegador o gestor de archivos que abre el APK. Después de instalar, puedes volver a deshabilitarlo.
3. Abre **RutaCampus**. En **Mapa**, pulsa **Permitir ubicación**. Elige **Mientras la app está en uso** y **Precisa** si aparece esa opción. Activa **Ubicación** en el teléfono.
4. Si solo diste ubicación aproximada o bloqueaste solicitudes, usa **Ajustes → Aplicaciones → RutaCampus → Permisos → Ubicación**. Los nombres dependen del fabricante. Vuelve al mapa y espera una lectura con precisión de **20 m o mejor**, preferiblemente a cielo abierto.
5. La pantalla de mapa y los destinos funcionan desde cualquier sitio. Para iniciar una ruta real, debes estar cerca de un sendero incluido del **campus Matriz Sangolquí**. El APK contiene el plano y el grafo, así que pueden hacer la caminata sin Wi-Fi ni datos móviles. Mantén la app visible durante el recorrido.

Si el teléfono rechaza la instalación, apunta el mensaje exacto, modelo y versión de Android. Si ya estaba instalada una compilación del mismo proyecto con otra firma, Android exige quitar esa compilación antes de instalar la nueva. Al desinstalar se eliminan los permisos y preferencias de esa copia.

## Prueba de campo y fotos

Empiecen cerca del **Acceso peatonal** de la garita junto a la avenida General Rumiñahui o desde otro sendero dibujado. Seleccionen **Biblioteca Alejandro Segovia** como destino. Pueden usar Bloque Central si el paso hacia Biblioteca está cerrado.

| ID | Acción | Resultado esperado | Evidencia para el informe |
|---|---|---|---|
| P01 | Instala y abre la app. Entra en Inicio, Mapa y Lugares. | La barra muestra las tres pestañas y Lugares lista los destinos. | Capturas de Inicio y Lugares. |
| P02 | Antes de conceder permiso, abre Mapa y pulsa **Permitir ubicación**. Deniega una vez y observa la pantalla. | Android solicita permiso. Al denegar, Mapa informa que necesita ubicación precisa. **Iniciar ruta** permanece deshabilitado. | Captura del diálogo y del mensaje. |
| P03 | Concede ubicación precisa. Apaga la ubicación del teléfono y vuelve a Mapa. | Se muestra **GPS desactivado** y el acceso a ajustes. No se puede iniciar. | Captura de Mapa con GPS apagado. |
| P04 | Enciende la ubicación. Abre Mapa sin destino y espera señal. | Se ven coordenadas y punto azul. La app pide elegir un destino. | Captura de ubicación disponible y botón deshabilitado. |
| P05 | Elige Biblioteca desde Lugares. Pulsa **Iniciar ruta**. | Aparecen el destino, el recorrido verde y la distancia por senderos. | Captura de la ruta activa y foto del lugar de partida. |
| P06 | Con la ruta activa, ve a Lugares e intenta elegir otro destino. | La app pide cancelar la ruta actual. Al volver a Mapa, el destino original sigue seleccionado. | Captura del aviso y del destino original. |
| P07 | Vuelve a Mapa y camina por el sendero. Toma una captura en un punto intermedio. | Cambian la posición, el trazado y la distancia. | Captura intermedia y foto del sendero. Registra distancia inicial e intermedia. |
| P08 | Sigue hasta el marcador exterior del destino con buena señal. | **Destino alcanzado** aparece a 25 m o menos, con precisión de 20 m o mejor. | Captura del mensaje y foto del punto exterior de referencia. |
| P09 | Inicia una ruta hacia otro destino y pulsa **Cancelar ruta**. | Aparece **Ruta cancelada**, desaparece la línea verde y vuelves a poder elegir destino. | Captura tras cancelar. |
| P10 | Inicia otra ruta y desactiva Ubicación durante el recorrido. Actívala de nuevo. | La app pausa la ruta. Al recuperar una lectura utilizable, retoma el mismo destino y recalcula. | Captura de pausa y de recuperación. |
| P11 | Ya en el campus, apaga Wi-Fi y datos móviles dejando Ubicación encendida. | El plano y el cálculo funcionan cuando hay señal GPS. | Captura del estado de conectividad y de una ruta activa. |
| P12 | Con una ruta activa, gira el teléfono a horizontal y vuelve a vertical. Habilita la rotación automática si hace falta. | La ruta conserva el destino y retoma el cálculo cuando vuelve a recibir posición. | Capturas antes y después con el mismo destino. |

Para P04, si ya hay un destino seleccionado, cierra la app desde Recientes y ábrela otra vez para empezar sin selección. Para P08 usa el punto del plano. La biblioteca y los demás destinos tienen referencias en senderos exteriores. Si la recepción empeora, anota el error estimado y repite cerca del marcador. Si el botón sigue deshabilitado con GPS preciso, revisa la cobertura del plano en [Datos del mapa](DATOS_DEL_MAPA.md).

Tomen las capturas con la función del teléfono y las fotos del campus con su cámara. Anoten fecha, modelo, versión de Android, destino y resultado observado. Guarden archivos con nombres como `P05_ruta_inicio.png`, `P07_sendero.jpg` y `P08_destino.png`. Eviten incluir caras o información personal en las evidencias.

## Cómo armar el informe

1. **Portada y objetivo.** Identifiquen curso, integrantes, caso 3 y propósito de RutaCampus.
2. **Investigación de hardware.** Expliquen el proveedor GPS de Android, la diferencia entre permiso aproximado y preciso y cómo influyen cielo abierto, interiores y precisión reportada. Incluyan el manifiesto y el registro del listener.
3. **Arquitectura.** Copien o redibujen el diagrama de [Arquitectura](ARQUITECTURA.md). Expliquen MVVM con la lección 2.1.1 y los ejemplos de 2P, y usen la lección 2.2.1 para el manifiesto, las vistas XML y la navegación. Describan la secuencia elegir lugar → recibir GPS → calcular ruta → actualizar mapa → llegar o cancelar.
4. **Implementación.** Incluyan una captura de cada pestaña y expliquen el grafo peatonal, Dijkstra, los límites de 65 m de cobertura, 20 m de precisión y 25 m de llegada. Citen [Datos del mapa](DATOS_DEL_MAPA.md).
5. **Pruebas y resultados.** Usen el registro de abajo. Para cada foto o captura, escriban qué regla demuestra. Etiqueten como simuladas las pruebas hechas con el emulador.
6. **Conclusiones.** Resuman qué comprobaron en sus teléfonos, qué efecto tuvo la calidad de señal y qué accesos o senderos requieren una revisión de campo.

| Prueba | Fecha, teléfono y Android | Resultado observado | Estado | Evidencia |
|---|---|---|---|---|
| P__ | | | Pendiente / cumple / falla | |
| P__ | | | Pendiente / cumple / falla | |

Pie sugerido para una evidencia. «Figura X. Ruta activa hacia [destino] en [teléfono]. Distancia aproximada de [valor] m al iniciar en [lugar]. Prueba P05».

## Verificación de la versión 1.1

Pasaron ocho pruebas unitarias sobre el cálculo de rutas y las reglas de sesión. Android Lint terminó con cero errores y cuatro avisos sobre dependencias y configuración de copia de seguridad. En un emulador con Android 14 se comprobó la solicitud y denegación del permiso, el inicio de una ruta sin Wi-Fi ni datos móviles, el bloqueo de cambio de destino durante la navegación, la cancelación y la pausa y recuperación al alternar la ubicación.

Con coordenadas simuladas, la distancia hacia Biblioteca pasó de 189 m a 51 m durante el desplazamiento y la app mostró «Destino alcanzado». Al girar la pantalla, el destino y la sesión activa se conservaron. La caminata con GPS de un teléfono y las fotos de campo quedan para las pruebas P01 a P12.

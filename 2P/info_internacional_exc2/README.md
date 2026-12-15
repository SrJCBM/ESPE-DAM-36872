# Caso práctico 4: Mundo · Clima y hora

Aplicación Android nativa en **Java y XML**. Selecciona un país y una ciudad, consulta Open-Meteo por HTTPS y comparte la selección y la caché con un App Widget.

## Funcionalidades

- Países y territorios ISO obtenidos de Android y ciudades buscadas por país mediante la API de geocodificación de Open-Meteo. No hace falta agregar países o ciudades al código.
- Temperatura, descripción e icono del clima, sensación térmica, humedad y viento.
- Hora local en vivo mediante `TextClock`, zona IANA y desplazamiento UTC.
- Selección y última consulta por ciudad en `SharedPreferences`; conserva los datos ante errores.
- Widget compacto con métricas e iconos, reloj, zona, actualización y apertura de la app desde el botón o la tarjeta.
- Fondos e iconos de día/noche según `is_day` de la API.
- Snackbar con Reintentar, estado de carga y diálogo de ayuda si el launcher no permite fijar widgets.

## Ejecutar

1. Abrir esta carpeta en Android Studio y sincronizar Gradle.
2. Usar JDK 21, Android SDK 36.1 y conexión a internet para descargar dependencias. El código Java usa compatibilidad 11; Android mínimo: API 24.
3. Ejecutar `app` en un emulador o teléfono Android.
4. Elegir el país, escribir al menos tres letras de la ciudad y seleccionar el resultado con su región. Después pulsar **Añadir widget al inicio**. Confirmar la operación en el launcher. También se puede añadir desde el selector de widgets del escritorio.

No se requiere clave API. La configuración local del SDK (`local.properties`) y los artefactos de compilación no se versionan.

```powershell
.\gradlew.bat :app:assembleDebug :app:testDebugUnitTest :app:lintDebug
```

APK generado: `app/build/outputs/apk/debug/app-debug.apk`.

## Explicación y validación

- [Guía de código de los 12 requisitos y secuencia de demostración](docs/GUIA_REQUISITOS.md).
- [Pruebas ejecutadas y alcance de la comprobación](docs/VALIDACION.md).

## Capturas auténticas del emulador

Las capturas corresponden a consultas y ciudades diferentes; los valores cambian con la API.

<img src="docs/capturas/aplicacion.png" width="300" alt="Aplicación mostrando São Paulo, Brasil, con las métricas meteorológicas" /> <img src="docs/capturas/widget.png" width="300" alt="Widget compacto mostrando São Paulo con iconos para las tres métricas" />

[Captura de la búsqueda de ciudades con región](docs/capturas/busqueda_ciudades.png).

## Detalles de funcionamiento

La API devuelve condiciones basadas en modelos meteorológicos. La geocodificación devuelve el ID de la ciudad, su región, coordenadas y zona; `timezone=auto` obtiene la zona para esas coordenadas; `TextClock` convierte el reloj del dispositivo a esa zona. Por ello, el reloj del dispositivo debe estar correctamente configurado.

La selección se guarda como JSON completo, incluyendo coordenadas y zona horaria. El widget puede actualizar el clima directamente sin repetir la búsqueda. Los IDs de geocodificación separan ciudades homónimas; las selecciones de la versión anterior se migran conservando su clima en caché. `LegacySelection` se usa solo para esa conversión, nunca para llenar los selectores.

La búsqueda espera 350 ms tras escribir y descarta las respuestas antiguas. Usa `countryCode` para limitar los resultados al país elegido y muestra la región para distinguir ciudades con el mismo nombre. Hay estados de búsqueda, sin coincidencias y error con Reintentar. Se conservan hasta 20 búsquedas y 20 ciudades recientes; sin red se pueden reutilizar los resultados guardados. Buscar una ciudad nueva requiere internet y depende de la cobertura del geocodificador.

La caché del clima tiene una vigencia de 30 minutos. Si procede de una versión anterior sin las métricas nuevas, se vuelve a consultar al abrir la app o seleccionar la ciudad. Todos los widgets siguen la misma selección global.

Android limita las actualizaciones periódicas del widget a un mínimo de 30 minutos; el reloj avanza por sí mismo y la actualización manual está disponible. Se declara un tamaño inicial de 4 × 2 celdas; la cuadrícula final depende del launcher. Los widgets instalados antes del cambio de tamaño pueden conservar su espacio reservado y requerir redimensionarse o añadirse de nuevo.

El wrapper usa una distribución nueva de Gradle 9.4.1 en `wrapper/dists-verified`, con SHA-256, para evitar la copia local dañada que provocaba errores de clases al sincronizar.

Referencias: [Geocodificación](https://open-meteo.com/en/docs/geocoding-api), [Locale de Android](https://developer.android.com/reference/java/util/Locale), [Open-Meteo](https://open-meteo.com/en/docs), [App Widgets en Android](https://developer.android.com/develop/ui/views/appwidgets/overview), [Material Components](https://github.com/material-components/material-components-android).

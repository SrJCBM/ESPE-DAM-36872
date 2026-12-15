# Caso práctico 4: Mundo · Clima y hora

Aplicación Android nativa en **Java y XML**. Selecciona un país y una ciudad, consulta Open-Meteo por HTTPS y comparte la selección y la caché con un App Widget.

## Funcionalidades

- País y ciudad con búsqueda en selectores Material; catálogo local de 12 países y 22 ciudades.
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
4. Elegir una ciudad y pulsar **Añadir widget al inicio**. Confirmar la operación en el launcher. También se puede añadir desde el selector de widgets del escritorio.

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

<img src="docs/capturas/aplicacion.png" width="300" alt="Aplicación mostrando Tokio de noche con las métricas meteorológicas" /> <img src="docs/capturas/widget.png" width="300" alt="Widget compacto mostrando Lima con iconos para las tres métricas" />

## Detalles de funcionamiento

La API devuelve condiciones basadas en modelos meteorológicos. `timezone=auto` obtiene la zona a partir de las coordenadas del catálogo; `TextClock` convierte el reloj del dispositivo a esa zona. Por ello, el reloj del dispositivo debe estar correctamente configurado.

La caché tiene una vigencia de 30 minutos. Si procede de una versión anterior sin las métricas nuevas, se vuelve a consultar al abrir la app o seleccionar la ciudad. Todos los widgets siguen la misma selección global.

Android limita las actualizaciones periódicas del widget a un mínimo de 30 minutos; el reloj avanza por sí mismo y la actualización manual está disponible. Se declara un tamaño inicial de 4 × 2 celdas; la cuadrícula final depende del launcher. Los widgets instalados antes del cambio de tamaño pueden conservar su espacio reservado y requerir redimensionarse o añadirse de nuevo.

El wrapper usa una distribución nueva de Gradle 9.4.1 en `wrapper/dists-verified`, con SHA-256, para evitar la copia local dañada que provocaba errores de clases al sincronizar.

Referencias: [Open-Meteo](https://open-meteo.com/en/docs), [App Widgets en Android](https://developer.android.com/develop/ui/views/appwidgets/overview), [Material Components](https://github.com/material-components/material-components-android).

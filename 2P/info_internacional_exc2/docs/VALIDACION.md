# Validación del caso práctico 4

Fecha: 15 de diciembre de 2026. Entorno: Windows, JDK de Android Studio y emulador Basico_API_34 (Android 14 / API 34).

## Compilación y análisis

Se ejecutó:

```powershell
.\gradlew.bat :app:assembleDebug :app:testDebugUnitTest :app:lintDebug :app:assembleDebugAndroidTest
```

Resultado: **BUILD SUCCESSFUL**. Seis pruebas unitarias aprobadas. Lint: **0 errores y 9 advertencias**: tres avisos de versiones disponibles y seis recomendaciones sobre drawables compuestos. El widget utiliza atributos de Android porque RemoteViews se infla en el launcher.

## Pruebas instrumentadas sin desinstalar la aplicación del usuario

```powershell
adb install -r app/build/outputs/apk/debug/app-debug.apk
adb install -r app/build/outputs/apk/androidTest/debug/app-debug-androidTest.apk
adb shell am instrument -w ec.espe.info_internacional_exc2.test/androidx.test.runner.AndroidJUnitRunner
```

Resultado: **OK (4 tests)**. Verifican persistencia de selección, inflación de RemoteViews y zona del reloj, migración de caché reciente sin métricas, y altura/legibilidad del widget a 250dp de ancho.

## Comprobaciones reales

- APK instalada mediante adb; apertura de la app y widget instalado en el launcher.
- Consultas reales a Open-Meteo y presentación de temperatura, sensación, humedad y viento.
- Búsqueda por “Jap” ofrece Japón; elegirlo guarda Tokio. El widget cambia automáticamente, con Asia/Tokyo, UTC +09:00 y fondo/icono nocturno según la respuesta real.
- Actualización manual del widget y apertura de MainActivity al tocar la tarjeta.
- Prueba sin internet: conserva temperatura y métricas en caché, muestra el error y la acción Reintentar. Se restableció la conectividad del emulador.
- Marca corta “Act. HH:mm” legible y métricas acompañadas por termómetro, gota y viento.

Las pruebas no sustituyen la validación en un teléfono ni garantizan la misma cuadrícula en todos los launchers. El tamaño inicial solicitado es 4 × 2; una instancia instalada antes puede conservar la reserva anterior. No se verificó un launcher sin soporte de fijado: su ruta de ayuda se revisó en código.

Las capturas finales están en [capturas](capturas/). Los datos son consultas reales de distintos momentos y ciudades.

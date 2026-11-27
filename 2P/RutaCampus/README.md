# RutaCampus

Aplicación Android nativa en Java y XML para el caso 3 de **Acceso a Hardware**. Permite recorrer a pie un sector del campus Matriz Sangolquí de la ESPE. El plano local incluye acceso peatonal, biblioteca, laboratorios, Bloque Central y comedor.

- [Instalación en Android, pruebas y evidencias para el informe](docs/GUIA_EQUIPO.md)
- [Arquitectura MVVM, GPS y relación con las diapositivas](docs/ARQUITECTURA.md)
- [Datos del plano y atribución](docs/DATOS_DEL_MAPA.md)

## Ejecutar o compilar

Abre esta carpeta como proyecto en Android Studio. Usa JDK 17, Android SDK 36 y el Gradle Wrapper del proyecto. Selecciona un emulador o un teléfono con depuración USB y ejecuta **Run app**. La primera sincronización puede requerir conexión para descargar dependencias.

Desde PowerShell en esta carpeta:

```powershell
.\gradlew.bat :app:assembleDebug :app:testDebugUnitTest :app:lintDebug
```

El APK de depuración se genera en `app/build/outputs/apk/debug/app-debug.apk`. La plataforma mínima es Android 6.0 (API 23). Para instalar en los teléfonos del equipo, comparte el APK generado. Funciona sin cuenta, claves de mapas o servidor y obtiene ubicación solo mientras la app está en primer plano.

## Flujo

**Inicio → Elegir destino → Lugares → Mapa → Permitir ubicación → Iniciar ruta.** En Android 12 o superior elige ubicación **Precisa**. En el plano, el círculo azul representa la posición GPS, el marcador naranja señala el destino y la línea verde indica el recorrido activo. Usa **Cancelar ruta** para cambiar de destino durante una navegación.

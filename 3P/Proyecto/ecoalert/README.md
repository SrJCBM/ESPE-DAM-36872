# EcoAlert

Aplicación Android para reportar lugares con acumulación de basura. Toma una foto, reconoce los residuos en el teléfono, añade la ubicación y permite seguir cada reporte: Pendiente, En atención o Resuelto.

Proyecto final de Aplicaciones Móviles, Universidad de las Fuerzas Armadas ESPE.

## Tecnologías

| Parte | Herramienta |
| --- | --- |
| Interfaz | Flutter, Material 3 y Atomic Design |
| Estado y navegación | Provider y GoRouter |
| Nube | Firebase Authentication, Cloud Firestore y Cloud Messaging |
| Datos locales | SQLite y SharedPreferences |
| Direcciones | API REST de Nominatim con Dio |
| Mapa | OpenStreetMap con flutter_map |
| Detección | YOLO11s sobre LiteRT |

## Estructura

```text
lib/
  core/          tema, formatos y configuración
  domain/        entidades, contratos y casos de uso
  data/          Firestore, SQLite, REST, GPS y modelo
  presentation/  vistas, ViewModels, rutas y componentes
functions/       avisos: Cloud Functions y proceso local
test/            pruebas unitarias y de interfaz
integration_test/ recorrido completo en Android
```

## Usar el proyecto de Firebase

La app usa el proyecto `ecoalert-f38a7` cuando se compila sin `EMULADOR`. Los valores están en `lib/firebase_options.dart` y en `android/app/src/release/res/values/firebase.xml`, y deben coincidir.

- Publicar el acceso por correo, las reglas y los índices: `firebase deploy --only auth,firestore`.
- Nombrar un administrador: la persona se registra en la app y, en la consola de Firestore, el campo `role` de su documento en `users` pasa a `administrador`.

## Probar con los emuladores de Firebase

Requiere Flutter 3.50, Node 22 o superior, Java 25 y Firebase CLI.

1. Instalar las dependencias: `flutter pub get` y `npm install --prefix functions`.
2. Iniciar Firebase: `firebase emulators:start --only auth,firestore,functions --project demo-ecoalert`.
3. Cargar los datos: `node functions/scripts/seed-emulator.js`.
4. Abrir la app: `flutter run --dart-define=EMULADOR=10.0.2.2`.

Las cuentas de demostración están en `functions/scripts/seed-emulator.js`. En un teléfono físico, `EMULADOR` lleva la IP del computador.

## Pruebas

- Unitarias y de interfaz: `flutter test`.
- Reglas y avisos: `npm test --prefix functions`, con los emuladores abiertos.
- Integración: `flutter test integration_test --dart-define=EMULADOR=10.0.2.2`.

## Avisos sin Cloud Functions

El plan Spark no incluye Cloud Functions ni Storage. Por eso:

- Las fotos se comprimen y se guardan en Firestore.
- `npm run avisos --prefix functions` envía las notificaciones mientras el proceso está abierto y, al arrancar, las que quedaron pendientes. Necesita `GOOGLE_APPLICATION_CREDENTIALS` con una cuenta de servicio guardada fuera del repositorio.

## Publicar

La firma usa `android/key.properties` y `android/ecoalert-upload.jks`. No se suben a git: conviene respaldarlos, porque Google Play exige la misma clave en cada actualización.

- APK: `flutter build apk --release`.
- App Distribution: `firebase appdistribution:distribute <apk> --app <id de la app>`. La versión 1.0.0 ya está publicada; los verificadores se invitan desde la consola.
- Google Play: `flutter build appbundle --release`.

## Límites

- El modelo confunde materiales y casi no reconoce residuos orgánicos. La persona puede corregir las categorías antes de enviar.
- El rol de administrador se asigna con `npm run admin --prefix functions`.

## Créditos

- Modelo: [BiaEye YOLO11s](https://huggingface.co/raneemsadeh/biaeye-yolo11s), entrenado con el conjunto TACO.
- Mapa y direcciones: colaboradores de OpenStreetMap.
- Tipografía: Plus Jakarta Sans, licencia OFL.

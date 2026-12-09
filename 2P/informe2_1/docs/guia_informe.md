# Guía para el Informe 2.1 — Cafetería ESPE

## Objetivo y alcance

La aplicación permite que un cliente consulte el catálogo, agregue productos
y confirme un pedido. El personal de cocina actualiza su estado. La API envía
avisos a los dispositivos del cliente mediante Firebase Cloud Messaging (FCM).

En la pantalla de catálogo, el icono de carrito agrega el producto y un toque
sobre la ficha abre su foto y descripción ampliada. Los menús contextuales
están en el carrito, para cambiar cantidades, y en la vista de cocina, para
avanzar el estado de cada pedido.

## Estructura sugerida para el informe

1. **Objetivo y avance de clase.** Indicar que el grupo reportó una instalación
   inicial relacionada con Firebase. Describir la implementación posterior de
   la app, la API y las notificaciones.
2. **Arquitectura.** Explicar la separación MVVM en Flutter, la API REST en
   Python, SQLite y Firebase Cloud Messaging.
3. **Flujo de usuario.** Mostrar el catálogo, una ficha ampliada, el carrito,
   el pedido registrado y el menú de cambio de estado de cocina.
4. **Generación de avisos.** Explicar cómo se registra el dispositivo y qué
   acciones generan los cuatro mensajes.
5. **Despliegue remoto.** Documentar la URL pública de la API, el APK y cómo se configura Firebase en el servidor.
6. **Pruebas y conclusiones.** Adjuntar capturas propias y distinguir entre
   envío aceptado por FCM y recepción observada en Android.

## Cuentas de demostración predeterminadas

| Perfil | Usuario | Contraseña | Acciones |
| --- | --- | --- | --- |
| Cliente | `cliente` | `Cafe2026` | Consulta, compra y recibe avisos |
| Cocina | `cocina` | `Cocina2026` | Consulta pedidos y actualiza el estado |

Estas cuentas pertenecen a la API REST de la práctica en local. Para Render, usa las cuentas de la sección **Acceso privado a la demo remota** de la copia del grupo. El servidor devuelve un
token Bearer para las solicitudes de la sesión. El token de registro de FCM
identifica al dispositivo receptor e interviene únicamente en los avisos.
Las contraseñas de la tabla son para pruebas locales. Si la API queda
accesible por Internet, define `CAFETERIA_CLIENTE_PASSWORD` y
`CAFETERIA_COCINA_PASSWORD` con valores distintos de al menos 12 caracteres,
y arranca la API con `--require-demo-passwords`.

## Arquitectura y fuentes para citar

| Componente | Función | Archivo de referencia |
| --- | --- | --- |
| Vistas Flutter | Pantallas de catálogo, carrito, pedidos y avisos | [view](../lib/view/) |
| ViewModel | Sesión, carrito, pedidos y avisos de la sesión | [cafeteria_viewmodel.dart](../lib/viewmodel/cafeteria_viewmodel.dart) |
| Modelos | Productos, pedidos y avisos | [model](../lib/model/) |
| Cliente REST | Envía peticiones de Flutter y agrega el Bearer | [api.dart](../lib/core/api.dart) |
| Cliente Firebase | Registra el dispositivo y recibe eventos de FCM | [push_service.dart](../lib/core/push_service.dart) |
| API REST y SQLite | Autentica, calcula importes, guarda pedidos y envía avisos | [api.py](../server/api.py) |

## Cómo se generan las notificaciones

1. El cliente inicia sesión y permite las notificaciones en Android. Flutter
   obtiene el token de registro de FCM y lo asocia con el cliente mediante
   `PUT /devices`. El indicador **Dispositivo registrado para notificaciones**
   confirma ese paso.
2. Al confirmar el carrito, Flutter llama a `POST /orders`. La API calcula el
   total con los precios del catálogo, guarda el pedido como **Registrado** y
   solicita el primer aviso.
3. Cocina usa el menú contextual del pedido. Cada cambio llama a
   `PATCH /orders/{id}/status`. La API valida que sea el siguiente estado,
   lo guarda y solicita el aviso correspondiente.
4. Para cada aviso, el servidor busca los tokens del cliente dueño del pedido
   y usa Firebase Admin SDK para enviar un mensaje a cada dispositivo. El
   mensaje incluye título, número de pedido, estado, `order_id` y `stage`.
5. En primer plano, Flutter incorpora el mensaje a **Avisos**. En segundo
   plano, Android muestra el aviso en la cortina de notificaciones y, al
   tocarlo, la app abre su bandeja.

| Acción | Estado guardado | Aviso esperado |
| --- | --- | --- |
| Cliente confirma el carrito | Registrado | «Pedido registrado» |
| Cocina inicia la preparación | En preparación | «Pedido actualizado» |
| Cocina termina la preparación | Listo | «Pedido actualizado» |
| Cocina entrega el pedido | Entregado | «Pedido actualizado» |

El campo `push` distingue `accepted` (FCM aceptó todos los envíos), `partial`
(aceptó algunos), `failed` (ningún envío aceptado), `no_device` (sin token
asociado) y `disabled` (FCM desactivado en la API). La recepción se comprueba
en Android. El pedido conserva el estado guardado si el envío falla.

[Envío desde Firebase Admin SDK](https://firebase.google.com/docs/cloud-messaging/send/admin-sdk) · [Recepción en Flutter](https://firebase.google.com/docs/cloud-messaging/flutter/receive-messages)

## Guion de demostración y evidencias

1. Abre dos instancias conectadas a la misma API. Usa el Android receptor como
   cliente y la otra instancia como cocina. Mantén abierta la sesión del
   cliente para conservar su registro de notificaciones.
2. Agrega un producto, amplía su foto y confirma el pedido. Captura el pedido
   en estado **Registrado** y su aviso.
3. Desde cocina, avanza a **En preparación** y **Listo**. Captura el menú y
   los avisos del cliente. Deja la app cliente en segundo plano antes de
   cambiar a **Entregado**.
4. Captura el aviso del sistema en Android. Ábrelo y comprueba que aterriza en
   **Avisos**. Anota el entorno que usó el grupo y los resultados reales.

Durante la implementación se comprobaron los cuatro avisos en un emulador
Android 14. El aviso de entrega llegó en segundo plano y abrió la bandeja.
Cada integrante puede repetir la secuencia para reunir sus propias capturas.

## Despliegue remoto en Render

La API de Cafetería ESPE quedó desplegada como servicio web Python en Render
Free, desde la rama `main` del repositorio
[ESPE-DAM-36872](https://github.com/SrJCBM/ESPE-DAM-36872).
El APK de entrega se compiló con la URL HTTPS del servicio, de modo que un
teléfono Android puede usarlo desde otra red sin conectar un cable USB.

| Elemento | Valor |
| --- | --- |
| API remota | [cafeteria-espe-demo.onrender.com](https://cafeteria-espe-demo.onrender.com/health) |
| Verificación del servicio | `GET /health` devuelve `{"ok":true,"fcm":true}` cuando la API y FCM están activos |
| APK remoto | `build/entrega/Cafeteria ESPE.apk` |
| Plan | Render Free con SQLite en el sistema de archivos de la instancia |
| Autenticación de demo | Usuarios `cliente` y `cocina` con contraseñas independientes configuradas en Render |

Render instala las dependencias y arranca el servidor con estos comandos:

```bash
pip install -r 2P/informe2_1/server/requirements.txt
python 2P/informe2_1/server/api.py --host 0.0.0.0 --port "$PORT" --require-demo-passwords
```

La cuenta de servicio de Firebase se configuró como un **Secret File** de
Render, `/etc/secrets/firebase-admin.json`.
La variable `GOOGLE_APPLICATION_CREDENTIALS` apunta a esa ruta.
El APK solo necesita los identificadores Android que Gradle incorpora a la
compilación. Cada integrante recibe el APK y las cuentas de la demo por
privado. La clave de Firebase permanece en el servidor.

### Resultado de la prueba remota

Desde Android 14 se inició sesión con el APK remoto, se vinculó el dispositivo
y se registró un pedido por HTTPS. El emulador recibió **Registrado**,
**En preparación** y **Listo** en **Avisos**. **Entregado** llegó con la app en
segundo plano y, al tocar la notificación de Android, se abrió **Avisos**.

Para la exposición, abre primero el [estado de la API](https://cafeteria-espe-demo.onrender.com/health)
y espera la respuesta con FCM activo. Render Free puede detener el servicio
por inactividad y borrar el SQLite local al reiniciar la instancia. Crea
el pedido durante la demo y usa dos instancias para mostrar cliente y cocina.
[Límites de Render Free](https://render.com/docs/free)

## Compartir el APK con Firebase

El grupo puede instalar un **APK ya compilado** y usar las dos cuentas de la
práctica. Para recibir avisos, el APK debe apuntar a la API compartida y el
servidor debe tener permiso para enviar mensajes al mismo proyecto Firebase.

| Archivo o acceso | Quién lo usa | Dónde va |
| --- | --- | --- |
| `google-services.json` | Quien compila Android | `android/app/google-services.json` |
| APK | Cada integrante | En su Android con Google Play Services |
| Cuenta de servicio o identidad del servidor | El proceso Python | Solo en el servidor |

Firebase genera `google-services.json` al registrar `com.example.informe2_1`.
Contiene identificadores de configuración de Android y Gradle los incorpora
al APK. Quien recibe el APK ya compilado puede instalarlo sin recibir ese
archivo por separado. Mantén el JSON con `private_key` fuera de la app, del
repositorio y de cualquier archivo compartido. [Configuración Android de Firebase](https://firebase.google.com/docs/android/google-services-plugin-and-file)

### Para que el grupo pruebe desde distintas computadoras o teléfonos

1. Mantén la API en una máquina accesible para el grupo, detrás de una URL
   HTTPS en una red privada o VPN del grupo. El servidor HTTP actual es para
   prácticas. Configura HTTPS en un proxy o en la infraestructura que aloje
   la API. Evita publicar la API con las contraseñas de demostración en
   Internet. Usa una ubicación persistente para el archivo SQLite.
2. Activa FCM en esa API. Puedes conservar tu JSON privado en esa máquina y
   señalarlo con `GOOGLE_APPLICATION_CREDENTIALS`, tal como indica el
   [README](../README.md#activar-firebase-cloud-messaging).
3. Desde la raíz del proyecto, compila con la URL real, accesible desde los
   teléfonos del grupo. Cambia el valor del ejemplo por tu dirección.

   ```powershell
   flutter build apk --debug --dart-define=API_URL=https://cafeteria.ejemplo.edu
   ```

4. Entrega `build/app/outputs/flutter-apk/app-debug.apk` y las cuentas de demo.
   Comprueba el acceso a la API y la recepción de un aviso en otro Android.
   El APK requiere que la API esté en ejecución.

Para una demostración presencial con un Android conectado por USB a la
computadora que ejecuta la API, puedes usar `adb reverse tcp:8765 tcp:8765`
y compilar con `--dart-define=API_URL=http://127.0.0.1:8765`. Para el emulador
en esa misma computadora, el valor predeterminado es `http://10.0.2.2:8765`.

### Servidor con credenciales de aplicación predeterminadas

Si alojas la API en un entorno de Google Cloud que admite identidades de
servicio, puedes asignar una cuenta de servicio al entorno y concederle
permiso de envío de FCM en el proyecto. Así el servidor obtiene credenciales
de aplicación predeterminadas (**ADC**) de su entorno, sin manejar un archivo
de clave privada. Habilita la API de FCM y ejecuta el servidor con:

```text
python server/api.py --fcm
```

Si el ID de proyecto que detecta el servidor difiere del proyecto Android,
configura `GOOGLE_CLOUD_PROJECT` con el ID del proyecto Firebase receptor.
Comprueba `GET /health` y prueba la recepción en un Android.
[ADC y permisos de envío](https://firebase.google.com/docs/cloud-messaging/send/v1-api)

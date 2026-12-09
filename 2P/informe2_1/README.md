# Informe 2.1 — Cafetería ESPE

Práctica Android de Aplicaciones Móviles. Incluye inicio de sesión, catálogo,
carrito, registro de pedidos y una vista de cocina. Los menús de tres puntos
actúan sobre la línea del carrito o el pedido seleccionado.

## Documentación del grupo

- [Guía para redactar el informe](docs/guia_informe.md)
- [Cómo compartir el APK con Firebase](docs/guia_informe.md#compartir-el-apk-con-firebase)

## Ejecutar en un emulador Android

Desde esta carpeta, inicia la API en una terminal:

```powershell
python server/api.py
```

Luego ejecuta la app en otra terminal:

```powershell
flutter pub get
flutter devices
flutter run -d emulator-5554
```

Usa el identificador que muestre `flutter devices`. La app usa
`http://10.0.2.2:8765` por defecto para llegar a la API desde el emulador.
Para un teléfono Android conectado por USB, puedes usar
`adb reverse tcp:8765 tcp:8765` y ejecutar Flutter con
`--dart-define=API_URL=http://127.0.0.1:8765`. El HTTP local se permite en la
compilación de depuración. El servidor escucha en la interfaz local por defecto.

| Perfil | Usuario | Contraseña de demostración |
| --- | --- | --- |
| Cliente | cliente | Cafe2026 |
| Cocina | cocina | Cocina2026 |

1. Entra como cliente. Pulsa el icono de carrito de un producto para añadirlo. Toca su ficha para ampliar la foto.
2. Ve a **Carrito** y pulsa **Confirmar pedido**. Comprueba **Registrado** en **Pedidos**.
3. Entra como cocina desde una segunda instancia o termina la sesión del cliente
   para verificar solo el flujo local. Actualiza el pedido desde su menú hasta
   **En preparación**, **Listo** y **Entregado**.
4. Si tienes configurado FCM, mantén la sesión del cliente abierta en el
   dispositivo receptor y usa otra instancia para cocina. Con la app cliente
   al frente, revisa **Avisos**. Con la app en segundo plano, revisa la cortina
   de notificaciones de Android. La bandeja de la app muestra los avisos
   recibidos o abiertos durante la sesión.

## Activar Firebase Cloud Messaging

1. En el proyecto Firebase del grupo registra la app Android con el identificador
   `com.example.informe2_1`. Descarga su `google-services.json` y colócalo en
   `android/app/google-services.json`.
2. Vuelve a ejecutar `flutter run -d emulator-5554` para compilar con esa
   configuración. Usa un emulador con Google Play o un teléfono compatible y
   concede el permiso de notificaciones al entrar como cliente.
3. Habilita la API de Firebase Cloud Messaging del proyecto. En la terminal del
   servidor, instala el SDK de Admin y configura una credencial del mismo
   proyecto. Guarda el archivo de credenciales fuera del repositorio.

   ```powershell
   python -m venv server/.venv
   & .\server\.venv\Scripts\python.exe -m pip install -r server/requirements.txt
   $env:GOOGLE_APPLICATION_CREDENTIALS = 'C:\ruta\cuenta-de-servicio.json'
   & .\server\.venv\Scripts\python.exe server/api.py
   ```

4. Confirma un pedido con el cliente y avanza cada estado desde cocina.
   Una respuesta `accepted` indica que FCM aceptó el envío. Comprueba la
   recepción en el dispositivo para dar por terminada la prueba.

En un servidor con identidad de servicio y credenciales predeterminadas de
Google (ADC), inicia la API con `python server/api.py --fcm`. El proceso usa la
identidad asignada al servidor para autorizar el envío.

Cuando se inicia sin FCM, la API conserva el flujo de pedidos y devuelve
`disabled` para el envío. Si no hay un dispositivo registrado, devuelve
`no_device`. Los pedidos se guardan en SQLite y las sesiones duran hasta el
cierre de sesión o el reinicio de la API. Las cuentas son para la práctica local.

## API REST

| Método y ruta | Operación |
| --- | --- |
| `GET /health` | Comprueba la API y el modo FCM |
| `POST /login` | Abre una sesión y entrega el token Bearer |
| `GET /products` | Consulta el catálogo |
| `POST /orders` | Registra un pedido y dispara el aviso de confirmación |
| `GET /orders` | Consulta pedidos propios o toda la cola de cocina |
| `PATCH /orders/{id}/status` | Avanza al siguiente estado y dispara el aviso |
| `PUT /devices` | Vincula al cliente con el token de FCM |
| `POST /logout` | Cierra la sesión y desvincula el dispositivo |

La API calcula los importes en centavos con los precios del catálogo. Un
fallo de FCM se informa por separado y el pedido conserva el estado confirmado.

Referencias oficiales
[Firebase en Flutter](https://firebase.google.com/docs/flutter/setup),
[recepción de mensajes](https://firebase.google.com/docs/cloud-messaging/flutter/receive-messages)
y [Firebase Admin SDK](https://firebase.google.com/docs/admin/setup).

## Estructura de Flutter

- `lib/main.dart` inicia la aplicación.
- `lib/model/` contiene los datos de productos, pedidos y avisos.
- `lib/view/` contiene las pantallas y la navegación.
- `lib/viewmodel/` coordina sesión, carrito, pedidos y estado de avisos.
- `lib/core/` contiene los clientes REST y Firebase, el tema y los widgets compartidos.

## Fotos del catálogo

Las fotos se incluyen en la app como recursos locales. [Licencia de Pexels](https://www.pexels.com/license/).

- Café latte, Teresa Jang. [Foto original](https://www.pexels.com/photo/elegant-latte-art-in-white-cup-on-dark-table-32228894/)
- Café moka, Doğu Tuncer. [Foto original](https://www.pexels.com/photo/delicious-coffee-with-cream-and-chocolate-15149174/)
- Té de frutos rojos, Anna Tukhfatullina. [Foto original](https://www.pexels.com/photo/clear-teapot-with-herbal-red-tea-and-berries-2633404/)
- Croissant, Mathias Reding. [Foto original](https://www.pexels.com/photo/golden-croissant-on-white-plate-minimalist-food-photography-30110688/)

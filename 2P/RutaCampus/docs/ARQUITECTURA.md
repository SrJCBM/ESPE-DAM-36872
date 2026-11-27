# Arquitectura MVVM de RutaCampus

RutaCampus resuelve el caso 3 de **Acceso a Hardware** en Android nativo con Java y XML. Las tres pestañas observan el mismo estado de navegación mediante un **ViewModel** de AndroidX.

| Parte | Archivos | Responsabilidad |
|---|---|---|
| Vista | `view/MainActivity.java`, `view/CampusMapView.java`, `res/layout/` y `res/menu/bottom_navigation.xml` | Presentar las tres pestañas. La actividad recibe los gestos, gestiona el diálogo y los ajustes de permisos, y entrega las posiciones GPS al ViewModel. Al observar `UiState`, formatea los valores y actualiza el plano. |
| ViewModel | `viewmodel/RouteViewModel.java` | Recibir acciones y lecturas del GPS, descartar lecturas vencidas, delegar las reglas y el cálculo al modelo y publicar destino, posición, distancia, ruta y estado por `LiveData`. Guarda el destino y la fase de la sesión con `SavedStateHandle`. |
| Modelo | `model/Campus.java`, `GeoPoint.java`, `RouteSession.java` y `RoutePlanner.java` | Representar lugares y senderos, aplicar reglas de la sesión y calcular recorridos. Estas clases son Java y funcionan en pruebas unitarias sin Android. |
| Fuentes de datos | `data/CampusRepository.java`, `data/GpsTracker.java` y `assets/campus.json` | Cargar el grafo y la cartografía local y leer el proveedor GPS de Android. |

```mermaid
flowchart LR
    GPS["LocationManager / GPS"] --> Tracker["GpsTracker"]
    Tracker -->|Posiciones GPS| View["MainActivity, XML y CampusMapView"]
    View -->|Acciones y posición| VM["RouteViewModel"]
    VM -->|UiState mediante LiveData| View
    VM -->|Reglas y cálculo| Model["RouteSession y RoutePlanner"]
    VM -->|Catálogo y grafo| Repo["CampusRepository"]
    Repo --> Asset["campus.json"]
```

Por ejemplo, al pulsar **Iniciar ruta**, la actividad llama a `startOrCancelRoute()`. El ViewModel usa el resultado de `RoutePlanner` para habilitar la transición de `RouteSession` y emite el nuevo estado. La actividad lo recibe mediante `observe()` y dibuja la ruta. Cada lectura del GPS repite el cálculo con la nueva posición mientras la app está visible.

## Referencias de trabajos de 2P

| Trabajo | Qué se retomó en RutaCampus |
|---|---|
| [Control académico](<../../Tarea 2.1/docs/APP_FLUTTER.md>) | Vistas que observan el estado de un ViewModel. En Flutter usan `ChangeNotifierProvider`. En RutaCampus, `ViewModelProvider` conserva el ViewModel y `LiveData` publica cada cambio. |
| [pr02_createapis](../../pr02_createapis/lib/presentation/viewmodels/producto_viewmodel.dart) | El ViewModel recibe la acción de la vista y delega la lógica. `RouteViewModel` delega el recorrido y la sesión a `RoutePlanner` y `RouteSession`. |
| `leccion02_serviciosuni` (ejemplo local de 2P, `reserva_viewmodel.dart`) | El ViewModel expone datos y estados que la vista usa para actualizarse. RutaCampus aplica esa idea al destino, la señal GPS y la navegación. |

## Ubicación y reglas

- El manifiesto declara `ACCESS_COARSE_LOCATION` y `ACCESS_FINE_LOCATION`. La vista solicita ambos a Android. Mapa informa cómo habilitar la ubicación precisa si el usuario la deniega o concede solo la aproximada.
- `GpsTracker` se suscribe a `GPS_PROVIDER` mientras la actividad está en primer plano. Solicita actualizaciones con intervalo mínimo de 2 s. Cuando la actividad se pausa, retira el listener y el ViewModel descarta la posición. Al volver, espera una lectura nueva.
- Para iniciar se necesita un destino, permiso preciso, proveedor activo, lectura de menos de 25 s, precisión estimada de 20 m o mejor y cobertura del grafo. El ViewModel publica si se puede iniciar.
- `RoutePlanner` proyecta la posición al segmento más próximo hasta 65 m. Usa Dijkstra sobre senderos conectados, con pesos en metros calculados mediante Haversine. La distancia de ruta incluye el tramo hasta el sendero, dibujado con una línea azul discontinua. Si hay posición y destino pero falta una ruta válida, la interfaz muestra la distancia en línea recta.
- `RouteSession` admite una sola ruta. Una lectura válida a 25 m o menos del punto exterior cambia el estado a **Destino alcanzado**. Cancelar retira la ruta y habilita el cambio de destino. Si se pierde la señal o se desactiva el GPS, la ruta activa queda en pausa y se recalcula cuando vuelve una lectura utilizable.
- `ViewModelProvider` conserva la sesión ante cambios de configuración. `SavedStateHandle` permite recuperar el destino y la fase si Android recrea el proceso con estado guardado. La posición vive en memoria y se descarta al pasar a segundo plano.

## Qué tomar de las diapositivas

| Material | Aplicación en RutaCampus |
|---|---|
| **2.1.1**, diap. 3–5 y 7 | Comparación de patrones, MVVM para Android nativo y gestión de estado compartido. Es la referencia para explicar el patrón elegido y el estado común de las tres vistas. |
| **2.1.2**, diap. 3–5 y 12–13 | Separación entre presentación, dominio y fuentes de datos. RutaCampus lee el JSON local y recibe eventos asíncronos del GPS. |
| **2.2.1**, diap. 4–14 y 19–24 | Estructura nativa de actividad, manifiesto, vistas XML y barra inferior. El recurso de hardware para RutaCampus es el GPS. |
| **2.2.2**, diap. 3–4, 6–7 y 11 | Controles avanzados y ejemplo de servicios del campus. RutaCampus usa una lista desplazable para elegir destino. |

Referencias técnicas. [ViewModel en Android Views](https://developer.android.com/topic/libraries/architecture/views/viewmodel) · [LiveData](https://developer.android.com/topic/libraries/architecture/livedata) · [SavedStateHandle](https://developer.android.com/topic/libraries/architecture/views/viewmodel/viewmodel-savedstate-views) · [Permisos de ubicación](https://developer.android.com/develop/sensors-and-location/location/permissions/runtime)

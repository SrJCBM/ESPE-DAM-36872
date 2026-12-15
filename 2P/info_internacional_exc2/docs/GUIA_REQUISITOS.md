# Guía de exposición: código por requisito

Las rutas se expresan desde la carpeta del proyecto. Cada enlace lleva al bloque de código correspondiente.

## 1. Seleccionar país y ciudad

**Mostrar:** [Country.load()](../app/src/main/java/ec/espe/info_internacional_exc2/Country.java#L17), [CitySearchRepository.search()](../app/src/main/java/ec/espe/info_internacional_exc2/CitySearchRepository.java#L61) y [scheduleCitySearch()](../app/src/main/java/ec/espe/info_internacional_exc2/MainActivity.java#L133).

**Explicar:** Country usa Locale.getISOCountries() y getDisplayCountry() para obtener los países de Android en español. Al elegir uno, chooseCountry() prepara el campo de ciudad. Escribir al menos tres letras dispara, tras 350 ms, una consulta a la API de geocodificación con name y countryCode. Los resultados muestran nombre y región; seleccionar uno entrega sus coordenadas y zona. No se agrega cada destino manualmente al código. La generación de búsqueda impide que una respuesta antigua sustituya la búsqueda nueva; isPerformingCompletion() evita buscar de nuevo al completar una sugerencia.

## 2. Mostrar el país y la ciudad

**Mostrar:** [render()](../app/src/main/java/ec/espe/info_internacional_exc2/MainActivity.java#L226).

**Explicar:** Lee la selección del repositorio y la coloca en place_country y place_city. En el widget se hace lo mismo con widget_country y widget_city.

## 3. Consultar temperatura por API REST

**Mostrar:** [fetch()](../app/src/main/java/ec/espe/info_internacional_exc2/WeatherRepository.java#L85).

**Explicar:** Construye una URL HTTPS de Open-Meteo con latitud y longitud, solicita temperature_2m, abre HttpURLConnection, comprueba HTTP 200 y lee el JSON. MainActivity.refresh() ejecuta la petición en un ExecutorService para no bloquear la interfaz.

## 4. Mostrar las condiciones meteorológicas

**Mostrar:** [description()](../app/src/main/java/ec/espe/info_internacional_exc2/WeatherData.java#L85) y [WeatherIcons.forWeather()](../app/src/main/java/ec/espe/info_internacional_exc2/WeatherIcons.java#L7).

**Explicar:** Convierte weather_code de WMO a una descripción en español y a un recurso vectorial. is_day distingue los iconos y fondos de día/noche. No se inventa una temperatura cuando la consulta falla.

## 5. Obtener y presentar la hora local

**Mostrar:** [TextClock de la app](../app/src/main/java/ec/espe/info_internacional_exc2/MainActivity.java#L245) y [TextClock del widget](../app/src/main/java/ec/espe/info_internacional_exc2/InternationalWidget.java#L71).

**Explicar:** La API entrega la zona con timezone=auto. TextClock usa el reloj del dispositivo y convierte la hora a esa zona IANA; avanza sin nuevas peticiones. La hora de actualización identifica cuándo se obtuvo el clima y no es el reloj local.

## 6. Mostrar la zona horaria

**Mostrar:** [utcOffsetText()](../app/src/main/java/ec/espe/info_internacional_exc2/WeatherData.java#L79) y [Zona del widget](../app/src/main/java/ec/espe/info_internacional_exc2/InternationalWidget.java#L72).

**Explicar:** Muestra el identificador IANA y su offset UTC calculado para la fecha actual. Las reglas de TimeZone contemplan el horario estacional de cada zona. City.zone conserva la zona obtenida en la búsqueda incluso cuando aún no hay datos meteorológicos.

## 7. Guardar selección con SharedPreferences

**Mostrar:** [select()](../app/src/main/java/ec/espe/info_internacional_exc2/WeatherRepository.java#L48) y [selected()](../app/src/main/java/ec/espe/info_internacional_exc2/WeatherRepository.java#L30).

**Explicar:** Guarda en international_weather el JSON completo de la ciudad (ID, país, nombre, región, coordenadas y zona). selected() la reconstruye al abrir la app; cached() conserva por separado el JSON meteorológico de cada ciudad. needsRefresh() reconoce la caché antigua o vencida.

## 8. Implementar el App Widget con todos los datos

**Mostrar:** [Layout del widget](../app/src/main/res/layout/widget_international.xml#L3) y [renderAll()](../app/src/main/java/ec/espe/info_internacional_exc2/InternationalWidget.java#L55).

**Explicar:** RemoteViews recibe país, ciudad, temperatura, descripción, icono, hora, zona y las tres métricas adicionales. selectCity() llama a renderAll() al guardar; también se actualiza al finalizar la consulta, sin exigir un toque en el widget.

## 9. Botones Actualizar y Abrir app

**Mostrar:** [PendingIntent y botones](../app/src/main/java/ec/espe/info_internacional_exc2/InternationalWidget.java#L101).

**Explicar:** Actualizar usa PendingIntent.getBroadcast() con la acción REFRESH dirigida al provider. Abrir app usa PendingIntent.getActivity() hacia MainActivity. La tarjeta comparte ese mismo intent de apertura. FLAG_IMMUTABLE y FLAG_UPDATE_CURRENT fijan su comportamiento.

## 10. Usar AppWidgetProvider, RemoteViews, PendingIntent y AppWidgetManager

**Mostrar:** [InternationalWidget](../app/src/main/java/ec/espe/info_internacional_exc2/InternationalWidget.java#L16); [registro del receiver](../app/src/main/AndroidManifest.xml#L27); [metadatos](../app/src/main/res/xml-v31/international_widget_info.xml#L2).

**Explicar:** AppWidgetProvider recibe eventos del sistema y del botón. RemoteViews describe la interfaz que dibuja el launcher. PendingIntent permite ejecutar las acciones desde otro proceso. AppWidgetManager obtiene los IDs y publica cada vista con updateAppWidget(). goAsync() mantiene vivo el broadcast durante la consulta acotada por timeouts.

## 11. Gestionar los errores de internet

**Mostrar:** [Controles de red en fetch()](../app/src/main/java/ec/espe/info_internacional_exc2/WeatherRepository.java#L85) y [Errores en refresh()](../app/src/main/java/ec/espe/info_internacional_exc2/MainActivity.java#L195).

**Explicar:** Comprueba la conectividad, limita tiempos de conexión/lectura y transforma fallos HTTP o JSON en mensajes claros. No borra la caché. La app muestra Snackbar con Reintentar; el widget conserva sus valores, muestra un aviso breve y puede emitir un Toast al fallar una actualización manual.

## 12. Instalar y comprobar el widget

**Mostrar:** [Fijar el widget](../app/src/main/java/ec/espe/info_internacional_exc2/MainActivity.java#L85) y [evidencia de validación](VALIDACION.md).

**Explicar:** requestPinAppWidget() solicita al launcher colocar el widget. Si no está disponible, se muestra un diálogo con instrucciones. Este requisito se demuestra ejecutando la app y el widget en Android, además de mostrar el código: no basta con compilar.

## Recorrido recomendado de la demostración

1. Abrir activity_main.xml y MainActivity: explicar selección, presentación y estado de carga.
2. Abrir Country, CitySearchRepository, City, WeatherRepository y WeatherData: seguir país → búsqueda geográfica → coordenadas → clima REST → JSON → modelo → caché. Mostrar los parámetros de las métricas nuevas.
3. Elegir Brasil, buscar “Sao Paulo” y seleccionar la región correcta. Volver al inicio y verificar que el widget sigue esa selección. Tokio permite mostrar un horario distinto y, cuando la API lo indica, el fondo nocturno.
4. Abrir InternationalWidget y widget_international.xml: señalar las cuatro clases exigidas y el TextClock. Distinguir la hora local de “Act. HH:mm”.
5. Pulsar Actualizar y Abrir app. Tocar la tarjeta para demostrar la apertura adicional.
6. Desactivar internet, actualizar y mostrar el error conservando los datos. Reactivar internet y usar Reintentar.
7. Cerrar y volver a abrir para comprobar SharedPreferences. Mostrar la opción de añadir el widget y las pruebas automatizadas.

## Qué no confundir durante la explicación

- El reloj del widget es TextClock; la marca de actualización es texto guardado del último clima.
- La zona y las coordenadas se guardan con la ciudad seleccionada; el reloj utiliza la hora del dispositivo.
- La búsqueda de destinos nuevos requiere internet. Sin conexión se conservan la selección, el clima y las búsquedas recientes guardadas.
- LegacySelection convierte datos de la versión anterior; no es el catálogo de países ni de ciudades.
- SharedPreferences es almacenamiento local, no una base de datos remota.
- El widget se dibuja con RemoteViews en el launcher; no es una Activity pequeña ni un servicio que consulta cada minuto.
- La selección es global: los widgets de la aplicación muestran la misma ciudad.

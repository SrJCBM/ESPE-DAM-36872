# Servicios Universitarios

Aplicación Flutter para explorar servicios del campus y guardar varias reservas
locales.

## Funcionalidades

- Inicio con GridView para Biblioteca, Cafetería, Laboratorios, Transporte,
  Bienestar Estudiantil y Soporte Técnico.
- BottomNavigationBar con Inicio, Reservas, Avisos y Perfil.
- Navegación a la reserva mediante la ruta nombrada `/reserva`; el servicio se
  envía como argumento.
- Selección de fecha y hora y guardado de la reserva.
- Persistencia de varias reservas (servicio, fecha y hora) con
  SharedPreferences.

## Organización

```text
lib/
  data/
    datasources/servicio_local_datasource.dart
    datasources/reserva_local_datasource.dart
    models/servicio_model.dart
    repositories/servicio_repository_impl.dart
    repositories/reserva_repository_impl.dart
  domain/
    entities/servicio.dart
    entities/reserva.dart
    repositories/servicio_repository.dart
    repositories/reserva_repository.dart
    usecases/obtener_servicios.dart
    usecases/obtener_reservas.dart
    usecases/guardar_reserva.dart
  presentation/
    routes/app_routes.dart
    viewmodels/servicio_viewmodel.dart
    viewmodels/reserva_viewmodel.dart
    views/inicio_view.dart
    views/reserva_view.dart
```

La capa de presentación usa Provider y ChangeNotifier. El ViewModel depende de
casos de uso y del contrato del repositorio. La reserva persiste localmente con
SharedPreferences.

## Ejecutar y probar

```powershell
flutter pub get
flutter run
flutter test
```

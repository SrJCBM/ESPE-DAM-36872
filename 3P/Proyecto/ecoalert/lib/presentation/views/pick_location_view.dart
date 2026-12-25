import 'package:flutter_map/flutter_map.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../domain/entities/geo_location.dart';
import '../widgets/atoms/map_attribution.dart';
import '../widgets/organisms/reports_map.dart';

/// Mapa que se mueve bajo un marcador fijo para elegir el punto del reporte.
class PickLocationView extends StatefulWidget {
  const PickLocationView({this.start, super.key});

  final GeoLocation? start;

  /// Devuelve el punto elegido, o `null` si la persona vuelve atrás.
  static Future<GeoLocation?> show(BuildContext context, GeoLocation? start) =>
      Navigator.of(
        context,
      ).push(MaterialPageRoute(builder: (_) => PickLocationView(start: start)));

  @override
  State<PickLocationView> createState() => _PickLocationViewState();
}

class _PickLocationViewState extends State<PickLocationView> {
  final _map = MapController();

  @override
  void dispose() {
    _map.dispose();
    super.dispose();
  }

  void _confirm() {
    final center = _map.camera.center;
    Navigator.pop(
      context,
      GeoLocation(latitude: center.latitude, longitude: center.longitude),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Elegir el punto')),
    body: Stack(
      alignment: Alignment.center,
      children: [
        FlutterMap(
          mapController: _map,
          options: MapOptions(
            initialCenter: widget.start?.point ?? ReportsMap.initialCenter,
            initialZoom: widget.start == null ? 13 : 17,
            minZoom: 5,
            maxZoom: 19,
            backgroundColor: AppColors.fill,
            interactionOptions: const InteractionOptions(
              flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
            ),
          ),
          children: const [OsmTiles(), MapAttribution()],
        ),
        // La punta del marcador señala el centro del mapa.
        const IgnorePointer(
          child: Padding(
            padding: EdgeInsets.only(bottom: 44),
            child: Icon(
              Icons.location_on,
              size: 48,
              color: AppColors.red,
              semanticLabel: 'Punto del reporte',
            ),
          ),
        ),
      ],
    ),
    bottomNavigationBar: SafeArea(
      minimum: const EdgeInsets.fromLTRB(16, 12, 16, 14),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Mueve el mapa para señalar el lugar.',
            style: Theme.of(context).textTheme.bodyMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              key: const Key('usar-punto'),
              onPressed: _confirm,
              child: const Text('Usar este punto'),
            ),
          ),
        ],
      ),
    ),
  );
}

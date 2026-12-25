import 'package:ecoalert/domain/entities/accumulation_level.dart';
import 'package:ecoalert/domain/entities/failure.dart';
import 'package:ecoalert/domain/entities/geo_location.dart';
import 'package:ecoalert/domain/entities/place.dart';
import 'package:ecoalert/domain/entities/report_status.dart';
import 'package:ecoalert/domain/entities/waste_category.dart';
import 'package:ecoalert/domain/usecases/auth_usecases.dart';
import 'package:ecoalert/domain/usecases/change_report_status.dart';
import 'package:ecoalert/domain/usecases/compute_sector_stats.dart';
import 'package:ecoalert/domain/usecases/filter_reports.dart';
import 'package:ecoalert/domain/usecases/find_critical_points.dart';
import 'package:ecoalert/domain/usecases/submit_report.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fakes.dart';

/// Desplaza el punto base hacia el norte los metros indicados.
GeoLocation north(double meters) => GeoLocation(
  latitude: quito.latitude + meters / 111195,
  longitude: quito.longitude,
);

void main() {
  group('Credenciales', () {
    test('acepta datos válidos', () {
      expect(CredentialRules.name('Ana Paz'), isNull);
      expect(CredentialRules.email(' ana.paz@espe.edu.ec '), isNull);
      expect(CredentialRules.password('Basura2026'), isNull);
    });

    test('rechaza correo sin dominio y contraseñas débiles', () {
      expect(CredentialRules.email('ana@espe'), isNotNull);
      expect(CredentialRules.password('corta1'), contains('8'));
      expect(CredentialRules.password('sololetras'), contains('números'));
    });

    test('no consulta el repositorio con datos inválidos', () {
      final repository = FakeAuthRepository();
      expect(
        () => SignIn(repository)(email: 'ana', password: 'x'),
        throwsA(isA<Failure>()),
      );
      expect(repository.calls, isEmpty);
    });
  });

  group('Envío del reporte', () {
    const place = Place(
      name: 'Av. Rumiñahui',
      sector: 'Norte',
      location: quito,
    );
    Future<SubmitResult> send(
      FakeReportRepository repository, {
      Set<WasteCategory> categories = const {WasteCategory.papel},
      String description = ' Cajas ',
    }) => SubmitReport(repository, clock: () => DateTime(2026, 12, 25))(
      userId: 'ana',
      photoPath: 'foto.jpg',
      place: place,
      level: AccumulationLevel.critico,
      categories: categories,
      description: description,
      confidence: 0.8,
    );

    test('crea un reporte pendiente con su historial', () async {
      final result = await send(FakeReportRepository());
      expect(result.delivered, isTrue);
      expect(result.report.status, ReportStatus.pendiente);
      expect(result.report.description, 'Cajas');
      expect(result.report.history.single.at, DateTime(2026, 12, 25));
    });

    test('informa que quedó en cola sin conexión', () async {
      final repository = FakeReportRepository()..isOnline = false;
      expect((await send(repository)).delivered, isFalse);
    });

    test('exige una categoría y limita la descripción', () {
      final repository = FakeReportRepository();
      expect(send(repository, categories: {}), throwsA(isA<Failure>()));
      expect(send(repository, description: 'x' * 281), throwsA(isA<Failure>()));
      expect(repository.submitted, isEmpty);
    });
  });

  group('Cambio de estado', () {
    test('avanza Pendiente → En atención → Resuelto', () async {
      final repository = FakeReportRepository([buildReport()]);
      final change = ChangeReportStatus(repository);
      await change(user: admin, report: repository.reports.single);
      await change(user: admin, report: repository.reports.single);
      expect(repository.changes.map((item) => item.$2), [
        ReportStatus.enAtencion,
        ReportStatus.resuelto,
      ]);
      expect(
        () => change(user: admin, report: repository.reports.single),
        throwsA(isA<Failure>()),
      );
    });

    test('un ciudadano no cambia estados', () {
      final repository = FakeReportRepository([buildReport()]);
      expect(
        () => ChangeReportStatus(repository)(
          user: citizen,
          report: repository.reports.single,
        ),
        throwsA(isA<Failure>()),
      );
    });
  });

  group('Puntos críticos', () {
    test('reúne tres reportes activos a menos de 150 m', () {
      final points = const FindCriticalPoints()([
        buildReport(id: 'a'),
        buildReport(id: 'b', location: north(60)),
        buildReport(id: 'c', location: north(120)),
        buildReport(id: 'lejos', location: north(900)),
      ]);
      expect(points.single.count, 3);
      expect(points.single.center.distanceTo(north(60)), lessThan(1));
    });

    test('ignora los resueltos y los grupos de dos', () {
      expect(
        const FindCriticalPoints()([
          buildReport(id: 'a'),
          buildReport(id: 'b', location: north(20)),
          buildReport(
            id: 'c',
            location: north(30),
            status: ReportStatus.resuelto,
          ),
        ]),
        isEmpty,
      );
    });
  });

  test('las estadísticas ordenan por reportes activos', () {
    final stats = const ComputeSectorStats()([
      buildReport(id: '1', sector: 'Sur', status: ReportStatus.resuelto),
      buildReport(id: '2', sector: 'Sur', status: ReportStatus.resuelto),
      buildReport(
        id: '3',
        sector: 'Norte',
        categories: {WasteCategory.plastico, WasteCategory.vidrio},
      ),
    ]);
    expect(stats.map((item) => item.sector), ['Norte', 'Sur']);
    expect(stats.first.critical, 1);
    expect(stats.first.byCategory[WasteCategory.vidrio], 1);
    expect(stats.last.resolvedRatio, 1);
  });

  test('el filtro combina estado y texto sin tildes', () {
    final reports = [
      buildReport(id: '1', placeName: 'Av. Rumiñahui'),
      buildReport(id: '2', placeName: 'Mercado Iñaquito'),
      buildReport(
        id: '3',
        placeName: 'Rumiñahui y Sexta',
        status: ReportStatus.resuelto,
      ),
    ];
    final found = const FilterReports()(
      reports,
      status: ReportStatus.pendiente,
      query: 'ruminahui',
    );
    expect(found.map((report) => report.id), ['1']);
  });

  test('el lugar no repite el sector que ya nombra', () {
    final report = buildReport();
    expect(
      report
          .copyWith(placeName: 'Parque La Carolina', sector: 'La Carolina')
          .fullPlace,
      'Parque La Carolina',
    );
    expect(
      report
          .copyWith(placeName: 'Calle Japón', sector: 'La Carolina')
          .fullPlace,
      'Calle Japón, La Carolina',
    );
  });
}

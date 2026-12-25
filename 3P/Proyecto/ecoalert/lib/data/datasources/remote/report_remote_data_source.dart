import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../domain/entities/report.dart';
import '../../../domain/entities/report_status.dart';
import '../../models/report_model.dart';

/// Acceso a los reportes en Cloud Firestore.
class ReportRemoteDataSource {
  ReportRemoteDataSource(this._firestore, {this.limit = 300});

  final FirebaseFirestore _firestore;
  final int limit;

  CollectionReference<Map<String, dynamic>> get _reports =>
      _firestore.collection('reports');

  String newId() => _reports.doc().id;

  /// Un documento dañado se omite para no ocultar los demás.
  Stream<List<Report>> watch() => _reports
      .orderBy('createdAt', descending: true)
      .limit(limit)
      .snapshots()
      .map(
        (snapshot) => [
          for (final doc in snapshot.docs)
            ?ReportModel.tryFromFirestore(doc.id, doc.data()),
        ],
      );

  Future<bool> exists(String id) async =>
      (await _reports.doc(id).get(const GetOptions(source: Source.server)))
          .exists;

  Future<void> create(Report report) =>
      _reports.doc(report.id).set(ReportModel.toFirestore(report));

  /// Registra el cambio y deja el aviso para el autor del reporte.
  Future<void> changeStatus(Report report, StatusChange change) {
    final note = change.note.isEmpty ? '' : ' ${change.note}';
    final batch = _firestore.batch()
      ..update(_reports.doc(report.id), {
        'status': change.status.name,
        'updatedAt': Timestamp.fromDate(change.at),
        'history': FieldValue.arrayUnion([
          ReportModel.changeToFirestore(change),
        ]),
      })
      ..set(
        _firestore
            .collection('users')
            .doc(report.userId)
            .collection('notifications')
            .doc(),
        {
          'title': change.status == ReportStatus.resuelto
              ? 'Tu reporte fue resuelto'
              : 'Tu reporte está en atención',
          'body': '${report.placeName}.$note',
          'reportId': report.id,
          'read': false,
          'createdAt': Timestamp.fromDate(change.at),
          'pushedAt': null,
        },
      );
    return batch.commit();
  }
}

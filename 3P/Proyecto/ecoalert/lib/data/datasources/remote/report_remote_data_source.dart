import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../domain/entities/report.dart';
import '../../../domain/entities/report_status.dart';
import '../../models/report_model.dart';

/// Acceso a los reportes y a sus fotografías en Cloud Firestore.
class ReportRemoteDataSource {
  ReportRemoteDataSource(this._firestore, {this.limit = 300});

  final FirebaseFirestore _firestore;
  final int limit;

  CollectionReference<Map<String, dynamic>> get _reports =>
      _firestore.collection('reports');

  CollectionReference<Map<String, dynamic>> get _photos =>
      _firestore.collection('reportPhotos');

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

  /// Guarda el reporte y su foto en una sola operación atómica.
  Future<void> create(Report report, Uint8List photo) {
    final batch = _firestore.batch()
      ..set(_reports.doc(report.id), ReportModel.toFirestore(report))
      ..set(_photos.doc(report.id), {
        'userId': report.userId,
        'bytes': Blob(photo),
        'createdAt': Timestamp.fromDate(report.createdAt),
      });
    return batch.commit();
  }

  /// Las fotos no cambian: primero se consulta la copia del dispositivo.
  Future<Uint8List?> photo(String id) async {
    final reference = _photos.doc(id);
    DocumentSnapshot<Map<String, dynamic>>? snapshot;
    try {
      snapshot = await reference.get(const GetOptions(source: Source.cache));
    } on FirebaseException {
      snapshot = null;
    }
    if (snapshot == null || !snapshot.exists) snapshot = await reference.get();
    return (snapshot.data()?['bytes'] as Blob?)?.bytes;
  }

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

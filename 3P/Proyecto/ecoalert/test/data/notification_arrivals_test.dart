import 'package:cloud_firestore/cloud_firestore.dart' show Timestamp;
import 'package:ecoalert/data/repositories/firebase_notification_repository.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'solo anuncia los avisos nuevos, aunque su reloj esté atrasado',
    () async {
      final notifications = FakeFirebaseFirestore().collection('avisos');
      Future<void> add(String id, DateTime at) => notifications.doc(id).set({
        'title': id,
        'body': '',
        'createdAt': Timestamp.fromDate(at),
      });
      await add('anterior', DateTime(2026, 12, 20));

      final titles = <String>[];
      final subscription = FirebaseNotificationRepository.arrivals(
        notifications,
      ).listen((notification) => titles.add(notification.title));
      await pumpEventQueue();
      await add('atrasado', DateTime(2026, 12, 19));
      await pumpEventQueue();
      await notifications.doc('anterior').update({'read': true});
      await pumpEventQueue();

      expect(titles, ['atrasado']);
      await subscription.cancel();
    },
  );
}

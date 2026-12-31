import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../reminders/data/care_notification_service.dart';
import 'plant_store.dart';

final plantStoreProvider = ChangeNotifierProvider<PlantStore>((ref) {
  final store = PlantStore();
  store.addListener(() {
    unawaited(
      CareNotificationService.instance
          .synchronize(store.plants)
          .catchError((_) {}),
    );
  });
  store.load();
  return store;
});

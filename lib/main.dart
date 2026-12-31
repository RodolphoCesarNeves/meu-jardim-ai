import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app.dart';
import 'features/reminders/data/care_notification_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await CareNotificationService.instance.initialize();
  } catch (_) {
    // Notification failures must not prevent the garden app from opening.
  }
  runApp(const ProviderScope(child: MeuJardimApp()));
}

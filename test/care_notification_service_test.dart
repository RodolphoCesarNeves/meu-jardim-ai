import 'package:flutter_test/flutter_test.dart';
import 'package:meu_jardim_ai/features/reminders/data/care_notification_service.dart';

void main() {
  group('CareNotificationService.notificationId', () {
    test('is stable for the same plant and task', () {
      final first = CareNotificationService.notificationId('plant-1', 'task-1');
      final second = CareNotificationService.notificationId('plant-1', 'task-1');

      expect(first, second);
      expect(first, greaterThan(0));
    });

    test('separates different plant and task combinations', () {
      final first = CareNotificationService.notificationId('plant-1', 'task-1');
      final otherTask = CareNotificationService.notificationId('plant-1', 'task-2');
      final otherPlant = CareNotificationService.notificationId('plant-2', 'task-1');

      expect(otherTask, isNot(first));
      expect(otherPlant, isNot(first));
    });
  });
}

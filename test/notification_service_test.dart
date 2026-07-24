import 'package:flutter_test/flutter_test.dart';
import 'package:clama_a_el/data/services/notification_service.dart';

/// `flutter_local_notifications`' platform interface is never registered
/// under `flutter test` (only real app embedding does that — see
/// `NotificationService`'s own doc comment on `_available`), so
/// `handleLaunchFromNotification()` always degrades gracefully here. This
/// covers its new return type specifically: `false` (never launched from a
/// proactive notification) rather than throwing, which is what
/// `AppGate` relies on to decide whether an App Open ad is even worth
/// considering for a given cold start.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('handleLaunchFromNotification returns false when the plugin is unavailable, never throws', () async {
    final result = await NotificationService().handleLaunchFromNotification();
    expect(result, isFalse);
  });
}

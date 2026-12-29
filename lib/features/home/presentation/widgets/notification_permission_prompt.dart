import 'package:material_ui/material_ui.dart';
import 'package:pnestaffapp/core/constants/app_constants.dart';
import 'package:pnestaffapp/core/di/injection.dart';
import 'package:pnestaffapp/core/notifications/notification_service.dart';
import 'package:pnestaffapp/core/storage/key_value_storage.dart';

/// Asks for notification permission once, the first time a signed-in
/// employee reaches home, instead of on the login screen at first launch.
/// Apple's HIG and Play's permission guidance both expect the request in
/// context, and push is optional (App Review 4.5.4): if denied, the employee
/// can turn it on later from Settings.
class NotificationPermissionPrompt extends StatefulWidget {
  const new({required this.child, super.key});

  final Widget child;

  @override
  State<NotificationPermissionPrompt> createState() =>
      _NotificationPermissionPromptState();
}

class _NotificationPermissionPromptState
    extends State<NotificationPermissionPrompt> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _askOnce());
  }

  Future<void> _askOnce() async {
    final storage = getIt<KeyValueStorage>();
    if (storage.getBool(StorageKeys.notificationPermissionAsked) ?? false) {
      return;
    }
    await storage.setBool(StorageKeys.notificationPermissionAsked, value: true);
    if (!mounted) return;
    await getIt<NotificationService>().requestPermission();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

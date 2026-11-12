import 'package:flutter/material.dart';

class PermissionBanner extends StatelessWidget {
  final bool isSmsGranted;
  final bool isNotificationGranted;
  final bool isBackgroundGranted;
  final bool isNotificationListenerActive;
  final VoidCallback onRequestPermissions;
  final VoidCallback onOpenSettings;
  final VoidCallback onOpenNotificationListener;

  const PermissionBanner({
    super.key,
    required this.isSmsGranted,
    required this.isNotificationGranted,
    required this.isBackgroundGranted,
    this.isNotificationListenerActive = true,
    required this.onRequestPermissions,
    required this.onOpenSettings,
    required this.onOpenNotificationListener,
  });

  bool get isAllGranted =>
      isSmsGranted &&
      isNotificationGranted &&
      isBackgroundGranted &&
      isNotificationListenerActive;

  @override
  Widget build(BuildContext context) {
    if (isAllGranted) {
      return const SizedBox.shrink();
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;

    // Detect which specific permission is missing for concise label
    String titleText = 'Auto-Tracking Paused';
    String missingSummary = 'SMS & Alert access needed';
    VoidCallback primaryAction = onRequestPermissions;
    String actionLabel = 'Enable';

    if (!isNotificationListenerActive) {
      titleText = 'UPI Notification Access Needed';
      missingSummary = 'Grant access to capture Google Pay & PhonePe';
      primaryAction = onOpenNotificationListener;
      actionLabel = 'Allow';
    } else if (!isSmsGranted) {
      missingSummary = 'Read SMS access needed for bank messages';
      primaryAction = onRequestPermissions;
      actionLabel = 'Enable';
    } else if (!isNotificationGranted) {
      missingSummary = 'Notification permission needed for alerts';
      primaryAction = onRequestPermissions;
      actionLabel = 'Enable';
    } else if (!isBackgroundGranted) {
      missingSummary = 'Background battery optimization needed';
      primaryAction = onOpenSettings;
      actionLabel = 'Settings';
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 4),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF241517) : const Color(0xFFFEF2F2),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: const Color(0xFFEF4444).withValues(alpha: isDark ? 0.4 : 0.3),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: const Color(0xFFEF4444).withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              !isNotificationListenerActive
                  ? Icons.notifications_active_rounded
                  : Icons.mark_email_unread_outlined,
              color: const Color(0xFFDC2626),
              size: 18,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  titleText,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFFDC2626),
                  ),
                ),
                Text(
                  missingSummary,
                  style: TextStyle(
                    fontSize: 11,
                    color: isDark ? Colors.white70 : const Color(0xFF7F1D1D),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFDC2626),
              foregroundColor: Colors.white,
              visualDensity: VisualDensity.compact,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 0),
              minimumSize: const Size(0, 32),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            onPressed: primaryAction,
            child: Text(
              actionLabel,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(width: 2),
          IconButton(
            icon: const Icon(Icons.settings_outlined, size: 18),
            visualDensity: VisualDensity.compact,
            padding: const EdgeInsets.all(4),
            constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
            color: isDark ? Colors.white60 : Colors.black45,
            tooltip: 'App Permissions Settings',
            onPressed: onOpenSettings,
          ),
        ],
      ),
    );
  }
}

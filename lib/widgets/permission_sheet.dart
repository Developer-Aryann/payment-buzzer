import 'package:flutter/material.dart';
import 'package:payment_tracker_app/Services/preferences_service.dart';
import 'package:payment_tracker_app/Services/sms_tracker_service.dart';
import 'package:payment_tracker_app/theme/app_theme.dart';

class PermissionSheet extends StatelessWidget {
  final VoidCallback onComplete;

  const PermissionSheet({super.key, required this.onComplete});

  static Future<void> show(BuildContext context, {required VoidCallback onComplete}) {
    return showModalBottomSheet(
      context: context,
      isDismissible: false,
      enableDrag: false,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => PermissionSheet(onComplete: onComplete),
    );
  }

  Future<void> _requestPermissions(BuildContext context) async {
    await PreferencesService().setPermissionsChecked(true);

    try {
      await SmsTrackerService().requestAllPermissions();
      final isListenerActive = await SmsTrackerService().isNotificationListenerActive();
      if (!isListenerActive) {
        await SmsTrackerService().openNotificationListenerSettings();
      }
    } catch (_) {}

    if (context.mounted) {
      Navigator.of(context).pop();
      onComplete();
    }
  }

  Future<void> _skipPermissions(BuildContext context) async {
    await PreferencesService().setPermissionsChecked(true);
    if (context.mounted) {
      Navigator.of(context).pop();
      onComplete();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 28),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF131C2E) : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Drag handle
          Center(
            child: Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 20),

          // Icon header
          Center(
            child: Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: AppTheme.primaryGreen.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.verified_user_rounded,
                color: AppTheme.primaryGreen,
                size: 32,
              ),
            ),
          ),
          const SizedBox(height: 16),

          const Text(
            'Enable Automatic Tracking',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 8),

          Text(
            'Payment Tracker automatically detects incoming UPI credits (Google Pay, PhonePe, Paytm, and Banks) so you never miss a payment.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              color: isDark ? Colors.white70 : Colors.black54,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 20),

          _buildFeatureRow(
            icon: Icons.sms_outlined,
            title: 'SMS Payment Reading',
            description:
                'Detects bank and UPI confirmation SMS alerts to record received payments instantly.',
            isDark: isDark,
          ),
          const SizedBox(height: 12),

          _buildFeatureRow(
            icon: Icons.notifications_active_outlined,
            title: 'UPI Notification Reading',
            description:
                'Captures real-time incoming payments from Google Pay, PhonePe, and Paytm popups.',
            isDark: isDark,
          ),
          const SizedBox(height: 12),

          _buildFeatureRow(
            icon: Icons.notifications_none_rounded,
            title: 'Instant Confirmation Alerts',
            description:
                'Shows immediate on-screen verification badges whenever an incoming credit arrives.',
            isDark: isDark,
          ),
          const SizedBox(height: 12),

          _buildFeatureRow(
            icon: Icons.lock_outline_rounded,
            title: '100% Local & Private',
            description:
                'All transaction records stay inside your device SQLite database. No external upload.',
            isDark: isDark,
          ),
          const SizedBox(height: 24),

          // Primary button
          ElevatedButton(
            onPressed: () => _requestPermissions(context),
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text(
              'Grant Permissions',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(height: 8),

          // Secondary button
          TextButton(
            onPressed: () => _skipPermissions(context),
            child: Text(
              'Continue with Manual Tracking',
              style: TextStyle(
                color: isDark ? Colors.white60 : Colors.black45,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFeatureRow({
    required IconData icon,
    required String title,
    required String description,
    required bool isDark,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 20, color: AppTheme.primaryGreen),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                description,
                style: TextStyle(
                  fontSize: 12,
                  color: isDark ? Colors.white60 : Colors.black45,
                  height: 1.3,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

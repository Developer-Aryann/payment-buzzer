import 'package:flutter/material.dart';
import 'package:payment_tracker_app/Services/sms_tracker_service.dart';
import 'package:payment_tracker_app/theme/app_theme.dart';

class PermissionsSheet extends StatefulWidget {
  final VoidCallback onSyncCompleted;

  const PermissionsSheet({super.key, required this.onSyncCompleted});

  @override
  State<PermissionsSheet> createState() => _PermissionsSheetState();
}

class _PermissionsSheetState extends State<PermissionsSheet> {
  final SmsTrackerService _tracker = SmsTrackerService();

  bool _isChecking = true;
  bool _isSyncing = false;
  bool _smsGranted = false;
  bool _notificationGranted = false;
  bool _listenerActive = false;

  @override
  void initState() {
    super.initState();
    _checkStatus();
  }

  Future<void> _checkStatus() async {
    setState(() => _isChecking = true);
    final statuses = await _tracker.checkPermissionStatuses();
    if (!mounted) return;
    setState(() {
      _smsGranted = statuses['sms'] ?? false;
      _notificationGranted = statuses['notification'] ?? false;
      _listenerActive = statuses['notificationListener'] ?? false;
      _isChecking = false;
    });
  }

  Future<void> _requestPermissions() async {
    await _tracker.requestAllPermissions();
    await _checkStatus();
    if (_smsGranted) {
      _syncSms();
    }
  }

  Future<void> _syncSms() async {
    setState(() => _isSyncing = true);
    final count = await _tracker.syncInboxSms(limit: 100);
    if (!mounted) return;
    setState(() => _isSyncing = false);

    widget.onSyncCompleted();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          count > 0
              ? 'Synced $count new payments from SMS!'
              : 'SMS scan complete. No new payments found.',
        ),
        backgroundColor: count > 0 ? AppTheme.primaryGreen : null,
      ),
    );
  }

  Future<void> _testSamplePayment() async {
    final payment = await _tracker.simulateSamplePayment();
    widget.onSyncCompleted();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Test payment of ₹${payment.amount} recorded!'),
        backgroundColor: AppTheme.primaryGreen,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF131C2E) : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: const EdgeInsets.all(20),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Handle bar
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Header
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryGreen.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.security_rounded,
                    color: AppTheme.primaryGreen,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Permissions & Tracking',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        'Automated bank & UPI detection setup',
                        style: TextStyle(fontSize: 12, color: Colors.grey),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            const SizedBox(height: 16),

            if (_isChecking)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(20),
                  child: CircularProgressIndicator(),
                ),
              )
            else ...[
              // Permission Cards
              _PermissionRow(
                icon: Icons.sms_rounded,
                title: 'SMS Permission',
                subtitle: 'Detects bank & UPI credit alerts from incoming SMS',
                isGranted: _smsGranted,
                onFix: _requestPermissions,
              ),
              const SizedBox(height: 10),
              _PermissionRow(
                icon: Icons.notifications_active_rounded,
                title: 'Notification Permission',
                subtitle: 'Alerts you instantly whenever a payment is received',
                isGranted: _notificationGranted,
                onFix: _requestPermissions,
              ),
              const SizedBox(height: 10),
              _PermissionRow(
                icon: Icons.app_shortcut_rounded,
                title: 'Notification Listener (UPI Apps)',
                subtitle: 'Captures popups from Google Pay, PhonePe & Paytm',
                isGranted: _listenerActive,
                onFix: () async {
                  await _tracker.openNotificationListenerSettings();
                  await Future.delayed(const Duration(seconds: 1));
                  _checkStatus();
                },
              ),

              const SizedBox(height: 20),

              // Action buttons
              if (!_smsGranted || !_notificationGranted)
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppTheme.primaryGreen,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: _requestPermissions,
                  icon: const Icon(Icons.verified_user_rounded),
                  label: const Text('Grant Required Permissions'),
                ),

              const SizedBox(height: 12),

              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: _isSyncing ? null : _syncSms,
                      icon: _isSyncing
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.sync_rounded),
                      label: Text(_isSyncing ? 'Scanning...' : 'Scan SMS Inbox'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: _testSamplePayment,
                      icon: const Icon(Icons.play_circle_outline_rounded),
                      label: const Text('Simulate Test'),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 8),

              TextButton.icon(
                onPressed: () => _tracker.openSettings(),
                icon: const Icon(Icons.settings_rounded, size: 16),
                label: const Text('Open Device App Settings'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _PermissionRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool isGranted;
  final VoidCallback onFix;

  const _PermissionRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.isGranted,
    required this.onFix,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isGranted
              ? AppTheme.primaryGreen.withValues(alpha: 0.3)
              : Colors.orange.withValues(alpha: 0.3),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: isGranted
                  ? AppTheme.primaryGreen.withValues(alpha: 0.15)
                  : Colors.orange.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              icon,
              color: isGranted ? AppTheme.primaryGreen : Colors.orange,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Icon(
                      isGranted
                          ? Icons.check_circle_rounded
                          : Icons.warning_amber_rounded,
                      size: 16,
                      color: isGranted ? AppTheme.primaryGreen : Colors.orange,
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(fontSize: 11, color: Colors.grey),
                ),
              ],
            ),
          ),
          if (!isGranted)
            TextButton(
              onPressed: onFix,
              style: TextButton.styleFrom(
                visualDensity: VisualDensity.compact,
                foregroundColor: Colors.orange,
              ),
              child: const Text('Enable', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
        ],
      ),
    );
  }
}

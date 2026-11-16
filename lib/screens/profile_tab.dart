import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:payment_tracker_app/Models/user_profile.dart';
import 'package:payment_tracker_app/Services/database_service.dart';
import 'package:payment_tracker_app/Services/pdf_service.dart';
import 'package:payment_tracker_app/Services/preferences_service.dart';
import 'package:payment_tracker_app/Services/sms_tracker_service.dart';
import 'package:payment_tracker_app/Services/voice_service.dart';
import 'package:payment_tracker_app/screens/legal_document_screen.dart';
import 'package:payment_tracker_app/widgets/edit_profile_dialog.dart';
import 'package:payment_tracker_app/widgets/upi_qr_dialog.dart';
import 'package:payment_tracker_app/theme/app_theme.dart';

class ProfileTab extends StatefulWidget {
  final VoidCallback onToggleTheme;
  final ThemeMode currentThemeMode;

  const ProfileTab({
    super.key,
    required this.onToggleTheme,
    required this.currentThemeMode,
  });

  @override
  State<ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends State<ProfileTab> with WidgetsBindingObserver {
  UserProfile _profile = const UserProfile();
  int _totalTransactions = 0;
  double _totalRevenue = 0.0;
  bool _isLoading = true;
  bool _voiceAlertEnabled = true;
  String _voiceLanguage = 'en-IN';
  bool _isSpeakingDemo = false;
  bool _isSpeakingText = false;
  bool _isNotificationListenerActive = false;
  final TextEditingController _speechTextController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadProfileData();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _speechTextController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _loadProfileData();
    }
  }

  Future<void> _loadProfileData() async {
    final results = await Future.wait([
      PreferencesService().getProfile(),
      DatabaseService().getPaymentsCount(),
      DatabaseService().getTotalAmount(),
      PreferencesService().isVoiceAlertEnabled(),
      PreferencesService().getVoiceLanguage(),
      SmsTrackerService().isNotificationListenerActive(),
    ]);

    if (mounted) {
      setState(() {
        _profile = results[0] as UserProfile;
        _totalTransactions = results[1] as int;
        _totalRevenue = results[2] as double;
        _voiceAlertEnabled = results[3] as bool;
        _voiceLanguage = results[4] as String;
        _isNotificationListenerActive = results[5] as bool;
        _isLoading = false;
      });
    }
  }

  Future<void> _playTypedText() async {
    final text = _speechTextController.text.trim();
    if (text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter some text to play audio.')),
      );
      return;
    }

    setState(() => _isSpeakingText = true);
    final success = await VoiceService().speakText(
      text,
      customLanguage: _voiceLanguage,
    );
    if (!mounted) return;
    setState(() => _isSpeakingText = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(success
            ? 'Text audio finished.'
            : 'Audio could not play. Check your device speech engine and volume.'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _showEditProfileDialog() {
    EditProfileDialog.show(
      context,
      profile: _profile,
      onSave: (updated) async {
        await PreferencesService().saveProfile(updated);
        if (mounted) {
          setState(() => _profile = updated);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Merchant profile saved!'),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      },
    );
  }

  Future<void> _exportFullStatement() async {
    final payments = await DatabaseService().getAllPayments();
    if (payments.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No transactions to export')),
        );
      }
      return;
    }

    try {
      final file = await PdfService().generateStatementPdf(
        payments: payments,
        profile: _profile,
        filterLabel: 'Complete Ledger',
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Statement PDF created!'),
            behavior: SnackBarBehavior.floating,
            action: SnackBarAction(
              label: 'Share',
              textColor: Colors.white,
              onPressed: () {
                PdfService().sharePdf(file, subject: 'Payment Statement');
              },
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Export failed: $e')),
        );
      }
    }
  }

  Future<void> _clearAllData() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Clear All Transactions?'),
        content: const Text(
          'This will permanently erase all payment records from your local database. This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Erase All Data'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await DatabaseService().clearAllPayments();
      await _loadProfileData();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('All transactions cleared'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    final hasBusiness = _profile.businessName.trim().isNotEmpty;
    final initials = hasBusiness
        ? _profile.businessName.trim().substring(0, 1).toUpperCase()
        : '';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Merchant Profile & Settings'),
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Profile Card
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF131C2E) : Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: isDark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0),
                ),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      Container(
                        width: 58,
                        height: 58,
                        decoration: BoxDecoration(
                          color: const Color(0xFF047857),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Center(
                          child: hasBusiness
                              ? Text(
                                  initials,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 24,
                                    fontWeight: FontWeight.bold,
                                  ),
                                )
                              : const Icon(
                                  Icons.storefront_rounded,
                                  color: Colors.white,
                                  size: 28,
                                ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              hasBusiness
                                  ? _profile.businessName
                                  : 'Setup Business Profile',
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              hasBusiness
                                  ? (_profile.businessProfile.isNotEmpty
                                      ? _profile.businessProfile
                                      : (_profile.ownerName.isNotEmpty
                                          ? _profile.ownerName
                                          : 'Configured Merchant'))
                                  : 'Tap edit to add your store details',
                              style: TextStyle(
                                fontSize: 13,
                                color: isDark ? Colors.white60 : Colors.black54,
                              ),
                            ),
                            if (_profile.upiId.isNotEmpty) ...[
                              const SizedBox(height: 2),
                              Text(
                                _profile.upiId,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppTheme.primaryGreen,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.qr_code_2_rounded, size: 22),
                        tooltip: 'Show UPI QR Code',
                        onPressed: () {
                          UpiQrDialog.show(
                            context,
                            profile: _profile,
                            onProfileUpdated: _loadProfileData,
                          );
                        },
                      ),
                      IconButton(
                        icon: const Icon(Icons.edit_outlined, size: 20),
                        tooltip: 'Edit Profile',
                        onPressed: _showEditProfileDialog,
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  const Divider(),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildSummaryStat(
                        label: 'Total Collected',
                        value: '₹${_totalRevenue.toStringAsFixed(2)}',
                        isDark: isDark,
                      ),
                      Container(
                        height: 24,
                        width: 1,
                        color: isDark ? Colors.white24 : Colors.black12,
                      ),
                      _buildSummaryStat(
                        label: 'Transactions',
                        value: '$_totalTransactions',
                        isDark: isDark,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Section 1: Appearance
            _buildSectionHeader('Appearance & Display', isDark),
            const SizedBox(height: 10),
            Container(
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF131C2E) : Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isDark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0),
                ),
              ),
              child: ListTile(
                leading: Icon(
                  isDark ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
                  color: AppTheme.primaryGreen,
                ),
                title: const Text('Theme Mode', style: TextStyle(fontSize: 14)),
                subtitle: Text(
                  isDark ? 'Dark Mode Enabled' : 'Light Mode Enabled',
                  style: const TextStyle(fontSize: 12),
                ),
                trailing: Switch(
                  value: isDark,
                  activeThumbColor: AppTheme.primaryGreen,
                  onChanged: (_) => widget.onToggleTheme(),
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Section: Voice Alert & Soundbox
            _buildSectionHeader('Voice Alert & Soundbox', isDark),
            const SizedBox(height: 10),
            Container(
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF131C2E) : Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isDark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0),
                ),
              ),
              child: Column(
                children: [
                  SwitchListTile(
                    secondary: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppTheme.primaryGreen.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.record_voice_over_rounded,
                        color: AppTheme.primaryGreen,
                        size: 20,
                      ),
                    ),
                    title: const Text(
                      'Payment Voice Alert',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                    ),
                    subtitle: const Text(
                      'Speaks out payment amount & sender in real-time',
                      style: TextStyle(fontSize: 12),
                    ),
                    value: _voiceAlertEnabled,
                    activeThumbColor: AppTheme.primaryGreen,
                    onChanged: (val) async {
                      await PreferencesService().setVoiceAlertEnabled(val);
                      setState(() => _voiceAlertEnabled = val);
                    },
                  ),
                  if (_voiceAlertEnabled) ...[
                    const Divider(height: 1),
                    // Announcement Language - Clean alignment without wrapping
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: AppTheme.gpayColor.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(
                              Icons.language_rounded,
                              color: AppTheme.gpayColor,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Announcement Language',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  _voiceLanguage == 'hi-IN'
                                      ? 'Hindi (हिंदी)'
                                      : 'English (Indian / International)',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: isDark ? Colors.white60 : Colors.black54,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                            decoration: BoxDecoration(
                              color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: isDark ? const Color(0xFF334155) : const Color(0xFFCBD5E1),
                                width: 0.8,
                              ),
                            ),
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<String>(
                                value: _voiceLanguage,
                                isDense: true,
                                icon: const Icon(Icons.arrow_drop_down_rounded, size: 20),
                                dropdownColor: isDark ? const Color(0xFF1E293B) : Colors.white,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: isDark ? Colors.white : Colors.black87,
                                ),
                                items: const [
                                  DropdownMenuItem(
                                    value: 'en-IN',
                                    child: Text('English'),
                                  ),
                                  DropdownMenuItem(
                                    value: 'hi-IN',
                                    child: Text('Hindi'),
                                  ),
                                ],
                                onChanged: (val) async {
                                  if (val != null) {
                                    await PreferencesService().setVoiceLanguage(val);
                                    setState(() => _voiceLanguage = val);
                                  }
                                },
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppTheme.phonePeColor.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          _isSpeakingDemo
                              ? Icons.volume_up_rounded
                              : Icons.play_circle_fill_rounded,
                          color: AppTheme.phonePeColor,
                          size: 20,
                        ),
                      ),
                      title: const Text(
                        'Test Voice Alert',
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        _isSpeakingDemo
                            ? 'Speaking soundbox alert now...'
                            : 'Tap to test soundbox audio alert for all payments',
                        style: const TextStyle(fontSize: 12),
                      ),
                      trailing: _isSpeakingDemo
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppTheme.phonePeColor,
                              ),
                            )
                          : const Icon(Icons.volume_up_rounded, size: 20),
                      onTap: _isSpeakingDemo
                          ? null
                          : () async {
                              setState(() => _isSpeakingDemo = true);
                              final success = await VoiceService().testVoiceAnnouncement(
                                customLanguage: _voiceLanguage,
                                currencySymbol: _profile.currencySymbol,
                                source: 'Google Pay',
                                payer: 'Rahul Sharma',
                                amount: 500.0,
                              );
                              if (!context.mounted) return;
                              setState(() => _isSpeakingDemo = false);
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(success
                                      ? 'Sample voice alert finished.'
                                      : 'Audio could not play. Check your device speech engine and volume.'),
                                  backgroundColor: success
                                      ? AppTheme.primaryDark
                                      : Colors.blueGrey,
                                  behavior: SnackBarBehavior.floating,
                                ),
                              );
                            },
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Text(
                            'Text to Audio',
                            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 8),
                          TextField(
                            controller: _speechTextController,
                            minLines: 2,
                            maxLines: 4,
                            textCapitalization: TextCapitalization.sentences,
                            decoration: const InputDecoration(
                              hintText: 'Type a message to hear it spoken',
                              border: OutlineInputBorder(),
                              isDense: true,
                            ),
                          ),
                          const SizedBox(height: 10),
                          FilledButton.icon(
                            onPressed: _isSpeakingText ? null : _playTypedText,
                            icon: _isSpeakingText
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Icon(Icons.volume_up_rounded),
                            label: Text(_isSpeakingText ? 'Speaking…' : 'Play Text'),
                            style: FilledButton.styleFrom(
                              backgroundColor: AppTheme.primaryGreen,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Section: Automatic Payment Tracking & Notifications
            _buildSectionHeader('Automatic Payment Tracking & Notifications', isDark),
            const SizedBox(height: 10),
            Container(
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF131C2E) : Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isDark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0),
                ),
              ),
              child: Column(
                children: [
                  ListTile(
                    leading: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: (_isNotificationListenerActive
                                ? AppTheme.primaryGreen
                                : Colors.amber.shade800)
                            .withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        _isNotificationListenerActive
                            ? Icons.notifications_active_rounded
                            : Icons.notification_important_rounded,
                        color: _isNotificationListenerActive
                            ? AppTheme.primaryGreen
                            : Colors.amber.shade800,
                        size: 20,
                      ),
                    ),
                    title: Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        const Text(
                          'Notification Access',
                          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: (_isNotificationListenerActive
                                    ? AppTheme.primaryGreen
                                    : Colors.amber.shade800)
                                .withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            _isNotificationListenerActive ? 'ACTIVE' : 'ACTION REQUIRED',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: _isNotificationListenerActive
                                  ? AppTheme.primaryGreen
                                  : Colors.amber.shade800,
                            ),
                          ),
                        ),
                      ],
                    ),
                    subtitle: Text(
                      _isNotificationListenerActive
                          ? 'Listening for Google Pay, PhonePe, Paytm & Bank payment alerts'
                          : 'Tap to grant Notification Access in Android Settings so UPI alerts are captured',
                      style: const TextStyle(fontSize: 12),
                    ),
                    trailing: _isNotificationListenerActive
                        ? const Icon(Icons.check_circle_rounded, color: AppTheme.primaryGreen, size: 20)
                        : TextButton(
                            style: TextButton.styleFrom(
                              foregroundColor: Colors.amber.shade800,
                              visualDensity: VisualDensity.compact,
                            ),
                            onPressed: () async {
                              await SmsTrackerService().openNotificationListenerSettings();
                            },
                            child: const Text('Enable', style: TextStyle(fontWeight: FontWeight.bold)),
                          ),
                    onTap: () async {
                      await SmsTrackerService().openNotificationListenerSettings();
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Section 2: Data & Reports
            _buildSectionHeader('Data & Reports', isDark),
            const SizedBox(height: 10),
            Container(
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF131C2E) : Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isDark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0),
                ),
              ),
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.picture_as_pdf_rounded,
                        color: AppTheme.primaryGreen),
                    title: const Text('Export Statement PDF',
                        style: TextStyle(fontSize: 14)),
                    subtitle: const Text('Generate a complete ledger report',
                        style: TextStyle(fontSize: 12)),
                    trailing: const Icon(Icons.chevron_right_rounded, size: 20),
                    onTap: _exportFullStatement,
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.security_rounded,
                        color: AppTheme.gpayColor),
                    title: const Text('App Permissions',
                        style: TextStyle(fontSize: 14)),
                    subtitle: const Text('SMS and notification tracking access',
                        style: TextStyle(fontSize: 12)),
                    trailing: const Icon(Icons.chevron_right_rounded, size: 20),
                    onTap: () => openAppSettings(),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.delete_outline_rounded,
                        color: Colors.redAccent),
                    title: const Text('Clear All Transactions',
                        style: TextStyle(fontSize: 14, color: Colors.redAccent)),
                    subtitle: const Text('Reset the transaction database',
                        style: TextStyle(fontSize: 12)),
                    trailing: const Icon(Icons.chevron_right_rounded, size: 20),
                    onTap: _clearAllData,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Section 3: Legal & Policy Compliance
            _buildSectionHeader('Legal & Compliance', isDark),
            const SizedBox(height: 10),
            Container(
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF131C2E) : Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isDark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0),
                ),
              ),
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.privacy_tip_outlined,
                        color: AppTheme.primaryGreen),
                    title: const Text('Privacy Policy',
                        style: TextStyle(fontSize: 14)),
                    subtitle: const Text('Zero cloud uploads • On-device local storage',
                        style: TextStyle(fontSize: 12)),
                    trailing: const Icon(Icons.chevron_right_rounded, size: 20),
                    onTap: () => LegalDocumentScreen.open(
                        context, LegalDocType.privacyPolicy),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: Icon(
                      Icons.gavel_rounded,
                      color: isDark ? const Color(0xFF60A5FA) : const Color(0xFF2563EB),
                    ),
                    title: const Text('Terms & Conditions',
                        style: TextStyle(fontSize: 14)),
                    subtitle: const Text('Merchant ledger agreement and service disclaimers',
                        style: TextStyle(fontSize: 12)),
                    trailing: const Icon(Icons.chevron_right_rounded, size: 20),
                    onTap: () => LegalDocumentScreen.open(
                        context, LegalDocType.termsAndConditions),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.verified_user_outlined,
                        color: Color(0xFFD97706)),
                    title: const Text('SMS & Financial Data Disclosure',
                        style: TextStyle(fontSize: 14)),
                    subtitle: const Text('Prominent disclosure for Google Play compliance',
                        style: TextStyle(fontSize: 12)),
                    trailing: const Icon(Icons.chevron_right_rounded, size: 20),
                    onTap: () => LegalDocumentScreen.open(
                        context, LegalDocType.smsPermissionDisclosure),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryStat({
    required String label,
    required String value,
    required bool isDark,
  }) {
    return Column(
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            color: isDark ? Colors.white54 : Colors.black45,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget _buildSectionHeader(String title, bool isDark) {
    return Text(
      title,
      style: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.bold,
        color: isDark ? Colors.white70 : Colors.black54,
        letterSpacing: 0.2,
      ),
    );
  }
}

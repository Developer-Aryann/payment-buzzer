import 'package:flutter/material.dart';
import 'package:payment_tracker_app/theme/app_theme.dart';

enum LegalDocType {
  privacyPolicy,
  termsAndConditions,
  smsPermissionDisclosure,
}

class LegalDocumentScreen extends StatelessWidget {
  final LegalDocType docType;

  const LegalDocumentScreen({
    super.key,
    required this.docType,
  });

  static void open(BuildContext context, LegalDocType type) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => LegalDocumentScreen(docType: type),
      ),
    );
  }

  String get _title {
    switch (docType) {
      case LegalDocType.privacyPolicy:
        return 'Privacy Policy';
      case LegalDocType.termsAndConditions:
        return 'Terms & Conditions';
      case LegalDocType.smsPermissionDisclosure:
        return 'SMS & Data Disclosure';
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _title,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeaderCard(context, isDark),
            const SizedBox(height: 20),
            _buildDocumentContent(context, isDark),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  Widget _buildHeaderCard(BuildContext context, bool isDark) {
    IconData icon;
    String badgeText;
    Color badgeColor;

    switch (docType) {
      case LegalDocType.privacyPolicy:
        icon = Icons.privacy_tip_outlined;
        badgeText = 'Google Play Compliance • Offline First';
        badgeColor = AppTheme.primaryGreen;
        break;
      case LegalDocType.termsAndConditions:
        icon = Icons.gavel_rounded;
        badgeText = 'Merchant Agreement • Last Updated Nov 2026';
        badgeColor = AppTheme.accentNavy;
        break;
      case LegalDocType.smsPermissionDisclosure:
        icon = Icons.verified_user_outlined;
        badgeText = 'Prominent In-App Permission Disclosure';
        badgeColor = const Color(0xFFD97706);
        break;
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF131C2E) : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: badgeColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: badgeColor, size: 24),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  badgeText,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: isDark ? Colors.white60 : Colors.black54,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDocumentContent(BuildContext context, bool isDark) {
    switch (docType) {
      case LegalDocType.privacyPolicy:
        return _buildPrivacyPolicy(context, isDark);
      case LegalDocType.termsAndConditions:
        return _buildTermsAndConditions(context, isDark);
      case LegalDocType.smsPermissionDisclosure:
        return _buildSmsDisclosure(context, isDark);
    }
  }

  // --- PRIVACY POLICY ---
  Widget _buildPrivacyPolicy(BuildContext context, bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _paragraph(
          'Effective Date: November 12, 2026\n'
          'Payment Tracker ("we", "our", or "the App") is committed to protecting your privacy and ensuring you have complete transparency into how your financial data is handled. This Privacy Policy governs your use of Payment Tracker on Android devices.',
          isDark,
        ),
        _sectionTitle('1. Zero Cloud Data Collection & Offline-First Design', isDark),
        _paragraph(
          '• 100% On-Device Processing: Payment Tracker is an offline-first bookkeeping application. All SMS parsing, transaction extraction, analytics calculation, and receipt generation occur entirely on your local device.\n'
          '• No External Server Transmission: We do not operate external databases, tracking servers, or analytics backend services. Your financial statements, transaction amounts, payer names, and merchant settings NEVER leave your phone.\n'
          '• No Third-Party Data Selling: We do not sell, rent, monetize, or trade any user financial data, contact info, or device identifiers under any circumstances.',
          isDark,
        ),
        _sectionTitle('2. How SMS Data Is Handled', isDark),
        _paragraph(
          'The App requests the READ_SMS and RECEIVE_SMS Android permissions solely to power automated payment tracking:\n'
          '• Targeted Parsing: The App uses strict local regex patterns to filter only financial credit alerts from verified banking handles and UPI services (such as Google Pay, PhonePe, Paytm, BHIM, HDFC, SBI, ICICI, Axis, PNB).\n'
          '• Personal Messages Ignored: All personal, conversational, and non-financial messages are discarded instantly from memory without ever being recorded.\n'
          '• Local Storage: The extracted payment data (amount, payer name, timestamp, UPI reference ID) is stored directly into your device\'s sandboxed SQLite database.',
          isDark,
        ),
        _sectionTitle('3. Device Permissions & Purpose', isDark),
        _paragraph(
          '• SMS (READ_SMS, RECEIVE_SMS): For automated real-time transaction detection and payment ledger bookkeeping.\n'
          '• Notifications (POST_NOTIFICATIONS): To display instant payment confirmation notifications and soundbox playback status.\n'
          '• Background Execution (REQUEST_IGNORE_BATTERY_OPTIMIZATIONS): To enable real-time text-to-speech audio announcements without being prematurely terminated by Android battery optimizations when your phone is locked or serving customers.\n'
          '• Storage & Media: Required only when you export statements or invoices as PDF files or share QR codes.',
          isDark,
        ),
        _sectionTitle('4. Data Deletion & User Rights', isDark),
        _paragraph(
          'You maintain full ownership and control of your bookkeeping data:\n'
          '• Single Record Deletion: You can tap any transaction in the dashboard to delete it permanently.\n'
          '• Complete Database Erase: In Profile & Settings, tap "Clear All Transactions" to wipe your local SQLite database clean.\n'
          '• App Uninstall: Uninstalling the application automatically deletes all local SQLite databases and shared preferences from your device storage.',
          isDark,
        ),
        _sectionTitle('5. Security Measures', isDark),
        _paragraph(
          'Your data is secured by Android\'s application sandbox. No other app installed on your device can access Payment Tracker\'s private SQLite database or preferences without root access.',
          isDark,
        ),
        _sectionTitle('6. Contact & Grievance Officer', isDark),
        _paragraph(
          'For any privacy inquiries, questions regarding Google Play compliance, or developer feedback, please contact:\n\n'
          'Payment Tracker Team\n'
          'Email: support@paymenttracker.local\n'
          'Response time: Within 48 hours',
          isDark,
        ),
      ],
    );
  }

  // --- TERMS & CONDITIONS ---
  Widget _buildTermsAndConditions(BuildContext context, bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _paragraph(
          'Last Updated: November 12, 2026\n'
          'Please read these Terms & Conditions carefully before using Payment Tracker. By downloading or accessing the application, you agree to be bound by these terms.',
          isDark,
        ),
        _sectionTitle('1. Scope of the Application', isDark),
        _paragraph(
          'Payment Tracker provides self-contained bookkeeping, SMS transaction parsing, UPI QR generation, and soundbox voice announcements for retail merchants and individuals. The App does NOT process money transfers or hold merchant funds. It serves exclusively as a digital recording ledger.',
          isDark,
        ),
        _sectionTitle('2. Accuracy of SMS Parsing', isDark),
        _paragraph(
          'Payment parsing algorithms rely on SMS notifications delivered by Indian telecommunications networks and financial institutions. While our regex algorithms are calibrated against major Indian bank and UPI formats, variations in bank SMS templates or network delivery delays may occasionally affect parsing. Merchants are advised to periodically verify the ledger against official bank statements.',
          isDark,
        ),
        _sectionTitle('3. UPI QR Code Payments', isDark),
        _paragraph(
          'The UPI QR code generated within the App adheres to the National Payments Corporation of India (NPCI) specification (upi://pay). Merchants are solely responsible for ensuring their registered Virtual Payment Address (VPA) and business name are correctly configured in Settings before displaying QR codes to customers.',
          isDark,
        ),
        _sectionTitle('4. Disclaimer of Financial Liability', isDark),
        _paragraph(
          'Payment Tracker is provided on an "AS IS" and "AS AVAILABLE" basis. To the maximum extent permitted by applicable Indian law, the developers shall not be liable for any indirect, incidental, or consequential damages resulting from transaction discrepancies or device failures.',
          isDark,
        ),
        _sectionTitle('5. Intellectual Property', isDark),
        _paragraph(
          'All trademarks, logos, and service names (Google Pay, PhonePe, Paytm, BHIM, etc.) cited within the app belong to their respective corporate owners and are used purely for nominative compatibility identification.',
          isDark,
        ),
      ],
    );
  }

  // --- SMS & DATA DISCLOSURE (GOOGLE PLAY REQUIREMENT) ---
  Widget _buildSmsDisclosure(BuildContext context, bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFFFEF3C7),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFF59E0B)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: const [
              Icon(Icons.info_rounded, color: Color(0xFFB45309), size: 22),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Prominent In-App Disclosure: Read SMS, Receive SMS & Battery Optimization permissions are core functionality requirements.',
                  style: TextStyle(
                    color: Color(0xFF92400E),
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    height: 1.35,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _sectionTitle('Why Does Payment Tracker Need SMS Permissions?', isDark),
        _paragraph(
          'Payment Tracker\'s core value proposition is automated bookkeeping for merchants. Without the READ_SMS and RECEIVE_SMS permissions:\n\n'
          '1. The App cannot detect when a customer completes a payment via Google Pay, PhonePe, Paytm, or BHIM.\n'
          '2. The real-time soundbox voice announcement ("Received ₹500 on Google Pay") cannot trigger.\n'
          '3. Merchants would be forced to manually enter every transaction by hand during busy hours.',
          isDark,
        ),
        _sectionTitle('Strict Limitations on SMS Usage', isDark),
        _paragraph(
          'In full accordance with the Google Play Developer Policy on Sensitive Permissions:\n'
          '• We ONLY inspect messages from verified banking sender IDs.\n'
          '• We NEVER read, store, or transmit personal text messages, contacts, or OTP credentials.\n'
          '• No SMS text is EVER uploaded to any cloud server or third-party service.\n'
          '• All parsing happens locally on your CPU using on-device regular expressions.',
          isDark,
        ),
        _sectionTitle('Why Is Background Permission Requested?', isDark),
        _paragraph(
          'Retail merchants require payment confirmation audio alerts while their phone is locked or while other POS applications are in use. The REQUEST_IGNORE_BATTERY_OPTIMIZATIONS permission prevents the Android system from aggressively terminating the SMS receiver service while your store is active.',
          isDark,
        ),
      ],
    );
  }

  Widget _sectionTitle(String title, bool isDark) {
    return Padding(
      padding: const EdgeInsets.only(top: 18, bottom: 6),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 14.5,
          fontWeight: FontWeight.bold,
          color: isDark ? Colors.white : const Color(0xFF0F172A),
        ),
      ),
    );
  }

  Widget _paragraph(String text, bool isDark) {
    return Text(
      text,
      style: TextStyle(
        fontSize: 13,
        height: 1.5,
        color: isDark ? const Color(0xFFCBD5E1) : const Color(0xFF334155),
      ),
    );
  }
}

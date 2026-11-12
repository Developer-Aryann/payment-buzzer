import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:payment_tracker_app/Models/payment.dart';
import 'package:payment_tracker_app/Services/database_service.dart';
import 'package:payment_tracker_app/Services/voice_service.dart';

class ParsedPaymentInfo {
  final double amount;
  final String source;
  final String payer;
  final String? refId;
  final DateTime dateTime;

  ParsedPaymentInfo({
    required this.amount,
    required this.source,
    required this.payer,
    this.refId,
    required this.dateTime,
  });
}

class SmsTrackerService {
  static final SmsTrackerService _instance = SmsTrackerService._internal();
  factory SmsTrackerService() => _instance;
  SmsTrackerService._internal();

  static const MethodChannel _channel =
      MethodChannel('com.example.payment_tracker_app/tracker');

  final DatabaseService _db = DatabaseService();

  // Stream controller to notify UI of newly detected payments in real time
  final StreamController<Payment> _newPaymentController =
      StreamController<Payment>.broadcast();
  Stream<Payment> get onNewPayment => _newPaymentController.stream;

  bool _isInitialized = false;
  bool _autoTrackEnabled = true;

  static final RegExp _amountRegex = RegExp(
    r'(?:rs\.?|inr|₹)\s*([\d,]+(?:\.\d{1,2})?)',
    caseSensitive: false,
  );
  static final RegExp _fallbackAmountRegex = RegExp(
    r'(?:received|credited|paid you|sent you)\s+(?:rs\.?|inr|₹)?\s*([\d,]+(?:\.\d{1,2})?)',
    caseSensitive: false,
  );
  static final List<RegExp> _payerPatterns = [
    RegExp(
        r'(?:from|by)\s+([A-Za-z0-9\s]{2,30}?)(?:\s+via|\s+on|\s+in|\s+into|\s+ref|\s+upi|\s+a\/c|\.|\;|\,|$)',
        caseSensitive: false),
    RegExp(r'^([A-Za-z\s]{2,25})\s+(?:paid you|sent you)',
        caseSensitive: false),
    RegExp(r'([A-Za-z\s]{2,25})\s+has\s+(?:sent|paid)', caseSensitive: false),
    RegExp(r'credited\s+by\s+([A-Za-z\s]{2,25})', caseSensitive: false),
    RegExp(r'received\s+from\s+([A-Za-z\s]{2,25})', caseSensitive: false),
  ];
  static final RegExp _refRegex = RegExp(
    r'(?:ref(?:\s+no)?|upi\s+ref|rrn|txn\s+id)[\s\:\-]+([A-Za-z0-9]{6,20})',
    caseSensitive: false,
  );
  static final RegExp _trailingPunctuation = RegExp(r'[\.\,\;]$');

  void setAutoTrackEnabled(bool enabled) {
    _autoTrackEnabled = enabled;
  }

  bool get isAutoTrackEnabled => _autoTrackEnabled;

  /// Initialize listener
  void init() {
    if (_isInitialized) return;
    _isInitialized = true;

    _channel.setMethodCallHandler((call) async {
      if (!_autoTrackEnabled) return;

      if (call.method == 'onSmsReceived') {
        final data = Map<String, dynamic>.from(call.arguments as Map);
        final body = data['body'] as String? ?? '';
        final sender = data['sender'] as String? ?? '';
        final timestamp = data['timestamp'] as int? ?? DateTime.now().millisecondsSinceEpoch;
        final dt = DateTime.fromMillisecondsSinceEpoch(timestamp);

        await _processIncomingText(body, sender: sender, dateTime: dt);
      } else if (call.method == 'onNotificationReceived') {
        final data = Map<String, dynamic>.from(call.arguments as Map);
        final title = data['title'] as String? ?? '';
        final text = data['text'] as String? ?? '';
        final pkg = data['package'] as String? ?? '';
        final timestamp = data['timestamp'] as int? ?? DateTime.now().millisecondsSinceEpoch;
        final dt = DateTime.fromMillisecondsSinceEpoch(timestamp);

        final combined = '$title $text'.trim();
        await _processIncomingText(combined, sender: pkg, dateTime: dt);
      }
    });
  }

  /// Process incoming text from SMS or Notification
  Future<Payment?> _processIncomingText(
    String message, {
    String? sender,
    DateTime? dateTime,
  }) async {
    final parsed = parsePaymentMessage(message, sender: sender, dateTime: dateTime);
    if (parsed == null) return null;

    final dt = parsed.dateTime.toIso8601String();
    final exists = await _db.paymentExists(parsed.amount, parsed.source, dt);
    if (exists) return null;

    final payment = Payment(
      amount: parsed.amount,
      source: parsed.source,
      payer: parsed.payer,
      dateTime: dt,
      invoiceId: parsed.refId,
    );

    final id = await _db.insertPayment(payment);
    final savedPayment = Payment(
      id: id,
      amount: payment.amount,
      source: payment.source,
      payer: payment.payer,
      dateTime: payment.dateTime,
      invoiceId: payment.invoiceId,
    );

    _newPaymentController.add(savedPayment);
    unawaited(VoiceService().announcePayment(savedPayment));
    return savedPayment;
  }

  /// Parse bank or UPI payment credit message
  ParsedPaymentInfo? parsePaymentMessage(
    String message, {
    String? sender,
    DateTime? dateTime,
  }) {
    if (message.isEmpty) return null;

    final lower = message.toLowerCase();

    // 1. Exclude Debit / Spent / Sent / OTP / Security alerts
    // Note: ensure 'paid you' or 'sent you' are NOT marked as debit!
    final isDebit = lower.contains('debited') ||
        lower.contains('withdrawn') ||
        (lower.contains('paid to') && !lower.contains('paid you')) ||
        (lower.contains('sent to') && !lower.contains('sent you')) ||
        lower.contains('spent on') ||
        lower.contains('deducted') ||
        lower.contains('atm wdl');

    final isOtpOrSpam = lower.contains('otp') ||
        lower.contains('verification code') ||
        lower.contains('password') ||
        lower.contains('secret code') ||
        lower.contains('do not share');

    if (isDebit || isOtpOrSpam) {
      return null;
    }

    // 2. Must contain credit/received keywords
    final isCredit = lower.contains('credited') ||
        lower.contains('received') ||
        lower.contains('paid you') ||
        lower.contains('sent you') ||
        lower.contains('deposited') ||
        lower.contains('transferred to') ||
        lower.contains('added to') ||
        lower.contains('payment of') ||
        lower.contains('payment received');

    if (!isCredit) {
      return null;
    }

    // 3. Extract Amount
    // Matches: Rs. 500, Rs 500.00, INR 1,500.50, ₹1500, ₹ 1,500.00
    final match = _amountRegex.firstMatch(message);

    double? amount;
    if (match != null) {
      final rawAmountStr = match.group(1)?.replaceAll(',', '');
      if (rawAmountStr != null) {
        amount = double.tryParse(rawAmountStr);
      }
    }

    // Fallback amount match: "received 500", "paid you 500", "sent you 500"
    if (amount == null) {
      final fbMatch = _fallbackAmountRegex.firstMatch(message);
      if (fbMatch != null) {
        final raw = fbMatch.group(1)?.replaceAll(',', '');
        if (raw != null) amount = double.tryParse(raw);
      }
    }

    if (amount == null || amount <= 0) {
      return null;
    }

    // 4. Detect Source
    String source = 'Bank Transfer';
    final combinedSender = '$sender $message'.toLowerCase();

    if (combinedSender.contains('google pay') ||
        combinedSender.contains('gpay') ||
        combinedSender.contains('paisa.user')) {
      source = 'Google Pay';
    } else if (combinedSender.contains('phonepe') ||
        combinedSender.contains('com.phonepe')) {
      source = 'PhonePe';
    } else if (combinedSender.contains('paytm') ||
        combinedSender.contains('one97')) {
      source = 'Paytm';
    } else if (combinedSender.contains('bhim') ||
        combinedSender.contains('upi')) {
      source = 'UPI';
    } else if (combinedSender.contains('sbi') || combinedSender.contains('sbin')) {
      source = 'SBI Bank';
    } else if (combinedSender.contains('hdfc')) {
      source = 'HDFC Bank';
    } else if (combinedSender.contains('icici')) {
      source = 'ICICI Bank';
    } else if (combinedSender.contains('axis')) {
      source = 'Axis Bank';
    } else if (combinedSender.contains('kotak')) {
      source = 'Kotak Bank';
    } else if (combinedSender.contains('pnb')) {
      source = 'PNB Bank';
    }

    // 5. Extract Payer Name
    String payer = 'Customer';
    for (final pattern in _payerPatterns) {
      final pMatch = pattern.firstMatch(message);
      if (pMatch != null) {
        var found = pMatch.group(1)?.trim();
        if (found != null &&
            found.isNotEmpty &&
            !found.toLowerCase().startsWith('rs') &&
            !found.toLowerCase().startsWith('inr') &&
            !found.toLowerCase().contains('account') &&
            !found.toLowerCase().contains('bank')) {
          // Clean up trailing punctuation
          found = found.replaceAll(_trailingPunctuation, '').trim();
          if (found.isNotEmpty) {
            payer = found;
            break;
          }
        }
      }
    }

    // 6. Extract Reference / UPI / Invoice Number if present
    String? refId;
    final refMatch = _refRegex.firstMatch(message);
    if (refMatch != null) {
      refId = refMatch.group(1);
    }

    return ParsedPaymentInfo(
      amount: amount,
      source: source,
      payer: payer,
      refId: refId,
      dateTime: dateTime ?? DateTime.now(),
    );
  }

  /// Sync payments from recent SMS inbox
  Future<int> syncInboxSms({int limit = 100}) async {
    try {
      final hasPermission = await Permission.sms.isGranted;
      if (!hasPermission) {
        final status = await Permission.sms.request();
        if (!status.isGranted) return 0;
      }

      final dynamic result = await _channel.invokeMethod('readInboxSms', {'limit': limit});
      if (result == null || result is! List) return 0;

      int addedCount = 0;
      for (final item in result) {
        if (item is Map) {
          final body = item['body'] as String? ?? '';
          final sender = item['sender'] as String? ?? '';
          final timestamp = item['timestamp'] as int? ?? DateTime.now().millisecondsSinceEpoch;
          final dt = DateTime.fromMillisecondsSinceEpoch(timestamp);

          final parsed = parsePaymentMessage(body, sender: sender, dateTime: dt);
          if (parsed != null) {
            final isoStr = parsed.dateTime.toIso8601String();
            final exists = await _db.paymentExists(parsed.amount, parsed.source, isoStr);
            if (!exists) {
              await _db.insertPayment(Payment(
                amount: parsed.amount,
                source: parsed.source,
                payer: parsed.payer,
                dateTime: isoStr,
                invoiceId: parsed.refId,
              ));
              addedCount++;
            }
          }
        }
      }

      return addedCount;
    } catch (e) {
      debugPrint('Error syncing inbox SMS: $e');
      return 0;
    }
  }

  /// Check permission statuses concurrently
  Future<Map<String, bool>> checkPermissionStatuses() async {
    bool smsGranted = false;
    bool notificationGranted = false;
    bool backgroundGranted = false;
    bool notificationListenerActive = false;

    try {
      final results = await Future.wait([
        Permission.sms.isGranted,
        Permission.notification.isGranted,
        Permission.ignoreBatteryOptimizations.isGranted,
        _channel.invokeMethod('isNotificationListenerActive'),
      ]);
      smsGranted = results[0] as bool;
      notificationGranted = results[1] as bool;
      backgroundGranted = results[2] as bool;
      notificationListenerActive = results[3] == true;
    } catch (e) {
      debugPrint('Error checking permissions: $e');
    }

    return {
      'sms': smsGranted,
      'notification': notificationGranted,
      'background': backgroundGranted,
      'notificationListener': notificationListenerActive,
    };
  }

  /// Request runtime permissions including background run
  Future<Map<Permission, PermissionStatus>> requestAllPermissions() async {
    final smsStatus = await Permission.sms.status;
    if (smsStatus.isPermanentlyDenied) {
      await openSettings();
      return {Permission.sms: PermissionStatus.permanentlyDenied};
    }

    final statuses = await [
      Permission.sms,
      Permission.notification,
    ].request();

    try {
      await Permission.ignoreBatteryOptimizations.request();
    } catch (_) {}

    final updatedSms = await Permission.sms.isGranted;
    if (!updatedSms) {
      final updatedStatus = await Permission.sms.status;
      if (updatedStatus.isPermanentlyDenied) {
        await openSettings();
      } else {
        try {
          await _channel.invokeMethod('requestSmsPermissionNative');
        } catch (_) {}
      }
    }

    return statuses;
  }

  /// Open application settings
  Future<void> openSettings() async {
    try {
      await _channel.invokeMethod('openAppSettings');
    } catch (_) {
      await openAppSettings();
    }
  }

  /// Open Notification Listener Settings in Android
  Future<void> openNotificationListenerSettings() async {
    try {
      await _channel.invokeMethod('openNotificationListenerSettings');
    } catch (e) {
      debugPrint('Error opening notification settings: $e');
    }
  }

  /// Checks if Notification Listener Service is currently active
  Future<bool> isNotificationListenerActive() async {
    try {
      final dynamic result =
          await _channel.invokeMethod('isNotificationListenerActive');
      return result == true;
    } catch (_) {
      return false;
    }
  }

  /// Simulate a payment notification to test the entire parsing,
  /// database insertion, UI update, and soundbox voice alert pipeline
  Future<Payment?> simulatePaymentNotification({
    double amount = 500.0,
    String source = 'Google Pay',
    String payer = 'Rahul Sharma',
    String? refId,
  }) async {
    final now = DateTime.now();
    final txnRef = refId ?? 'UPI${now.millisecondsSinceEpoch.toString().substring(5)}';

    // Format: "You have received ₹500 from Rahul Sharma in your Google Pay account"
    final message = 'You have received ₹${amount.toStringAsFixed(0)} from $payer in your $source account (UPI Ref: $txnRef)';

    return await _processIncomingText(
      message,
      sender: source,
      dateTime: now,
    );
  }

  /// Simulate sample payment for quick user testing
  Future<Payment> simulateSamplePayment({
    double amount = 350.0,
    String source = 'Google Pay',
    String payer = 'Rahul Sharma',
  }) async {
    final now = DateTime.now();
    final payment = Payment(
      amount: amount,
      source: source,
      payer: payer,
      dateTime: now.toIso8601String(),
      invoiceId: 'TEST${now.millisecondsSinceEpoch.toString().substring(7)}',
    );
    final id = await _db.insertPayment(payment);
    final saved = Payment(
      id: id,
      amount: payment.amount,
      source: payment.source,
      payer: payment.payer,
      dateTime: payment.dateTime,
      invoiceId: payment.invoiceId,
    );
    _newPaymentController.add(saved);
    unawaited(VoiceService().announcePayment(saved));
    return saved;
  }

  void dispose() {
    _newPaymentController.close();
  }
}

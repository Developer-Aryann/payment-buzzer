import 'package:payment_tracker_app/Services/sms_tracker_service.dart';
import 'package:payment_tracker_app/Models/payment.dart';
import 'package:payment_tracker_app/Services/database_service.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final SmsTrackerService _smsTracker = SmsTrackerService();
  final DatabaseService _db = DatabaseService();

  Future<void> init() async {
    _smsTracker.init();
  }

  Future<void> requestPermissions() async {
    await _smsTracker.requestAllPermissions();
  }

  Future<void> savePayment(String amount, String source, String payer) async {
    final payment = Payment(
      amount: double.tryParse(amount) ?? 0.0,
      source: source,
      payer: payer,
      dateTime: DateTime.now().toIso8601String(),
    );
    await _db.insertPayment(payment);
  }
}

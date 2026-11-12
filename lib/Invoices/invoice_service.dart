import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';
import 'package:payment_tracker_app/Models/payment.dart';
import 'package:payment_tracker_app/Services/database_service.dart';

class InvoiceService {
  static final InvoiceService _instance = InvoiceService._internal();
  factory InvoiceService() => _instance;
  InvoiceService._internal();

  final DatabaseService _db = DatabaseService();

  /// Generate a clean, professional text receipt/invoice
  String generateTextInvoice(
    Payment payment, {
    String businessName = 'Payment Tracker',
    String currencySymbol = '₹',
  }) {
    final dateFormat = DateFormat('dd MMM yyyy');
    final timeFormat = DateFormat('hh:mm:ss a');

    DateTime dt;
    try {
      dt = DateTime.parse(payment.dateTime);
    } catch (_) {
      dt = DateTime.now();
    }

    final currencyFormatter = NumberFormat.currency(
      locale: 'en_IN',
      symbol: currencySymbol,
      decimalDigits: 2,
    );

    final invoiceNum = payment.invoiceId ??
        'INV-${payment.id.toString().padLeft(6, '0')}';

    return '''
========================================
           $businessName
       OFFICIAL PAYMENT RECEIPT
========================================
Receipt No   : #$invoiceNum
Date         : ${dateFormat.format(dt)}
Time         : ${timeFormat.format(dt)}
Status       : COMPLETED (PAID)
----------------------------------------
Customer     : ${payment.payer.isEmpty ? 'Walk-in Customer' : payment.payer}
Payment Mode : ${payment.source.toUpperCase()}
Total Amount : ${currencyFormatter.format(payment.amount)}
----------------------------------------
Description  : Payment verified & received via ${payment.source}.

Thank you for your business!
========================================
''';
  }

  /// Share receipt via SharePlus (WhatsApp, Email, etc.)
  Future<void> shareReceipt(
    Payment payment, {
    String businessName = 'Payment Tracker',
    String currencySymbol = '₹',
  }) async {
    final invoiceText = generateTextInvoice(
      payment,
      businessName: businessName,
      currencySymbol: currencySymbol,
    );
    await SharePlus.instance.share(
      ShareParams(
        text: invoiceText,
        subject: 'Payment Receipt #${payment.id} from $businessName',
      ),
    );
  }

  /// Share multiple payments summary
  Future<void> shareSummaryReport({
    required List<Payment> payments,
    required double totalAmount,
    required String dateLabel,
    String businessName = 'Payment Tracker',
    String currencySymbol = '₹',
  }) async {
    final currencyFormatter = NumberFormat.currency(
      locale: 'en_IN',
      symbol: currencySymbol,
      decimalDigits: 2,
    );

    final buffer = StringBuffer();
    buffer.writeln('========================================');
    buffer.writeln('       $businessName - COLLECTION REPORT');
    buffer.writeln('========================================');
    buffer.writeln('Period       : $dateLabel');
    buffer.writeln('Total Txns   : ${payments.length}');
    buffer.writeln('Total Amount : ${currencyFormatter.format(totalAmount)}');
    buffer.writeln('----------------------------------------');
    for (int i = 0; i < payments.length; i++) {
      final p = payments[i];
      buffer.writeln('${i + 1}. ₹${p.amount.toStringAsFixed(2)} - ${p.payer} (${p.source})');
    }
    buffer.writeln('========================================');

    await SharePlus.instance.share(
      ShareParams(
        text: buffer.toString(),
        subject: 'Collection Report ($dateLabel) - $businessName',
      ),
    );
  }

  /// Get all payments for invoices
  Future<List<Payment>> getAllPaymentsForInvoices() async {
    return await _db.getAllPayments();
  }

  /// Get payments for a specific date range
  Future<List<Payment>> getPaymentsByDate(String date) async {
    return await _db.getPaymentsByDate(date);
  }
}

import 'package:flutter_test/flutter_test.dart';
import 'package:payment_tracker_app/Models/payment.dart';
import 'package:payment_tracker_app/Models/user_profile.dart';
import 'package:payment_tracker_app/Services/voice_service.dart';
import 'package:payment_tracker_app/screens/legal_document_screen.dart';
import 'package:payment_tracker_app/theme/app_theme.dart';

void main() {
  test('Payment model serialization test', () {
    final payment = Payment(
      id: 1,
      amount: 450.50,
      source: 'Google Pay',
      payer: 'Suresh Kumar',
      dateTime: '2026-11-12T00:00:00.000',
      invoiceId: 'INV-100',
    );

    final map = payment.toMap();
    expect(map['id'], 1);
    expect(map['amount'], 450.50);
    expect(map['source'], 'Google Pay');
    expect(map['payer'], 'Suresh Kumar');

    final reconstructed = Payment.fromMap(map);
    expect(reconstructed.id, 1);
    expect(reconstructed.amount, 450.50);
    expect(reconstructed.source, 'Google Pay');
    expect(reconstructed.payer, 'Suresh Kumar');
  });

  test('UserProfile model copyWith and serialization test', () {
    const profile = UserProfile(
      businessName: 'Apex Store',
      ownerName: 'Apex Owner',
      upiId: 'apex@upi',
      currencySymbol: '₹',
    );

    final map = profile.toMap();
    expect(map['businessName'], 'Apex Store');

    final updated = profile.copyWith(businessName: 'Super Apex Store');
    expect(updated.businessName, 'Super Apex Store');
    expect(updated.ownerName, 'Apex Owner');
  });

  test('AppTheme source color and icon mapping test', () {
    expect(AppTheme.getSourceColor('Google Pay'), AppTheme.gpayColor);
    expect(AppTheme.getSourceColor('PhonePe'), AppTheme.phonePeColor);
    expect(AppTheme.getSourceColor('Paytm'), AppTheme.paytmColor);
    expect(AppTheme.getSourceColor('Cash'), AppTheme.cashColor);
  });

  test('VoiceService announcement phrase test', () {
    final service = VoiceService();
    final english = service.buildAnnouncementText(
      amount: 500.0,
      source: 'Google Pay',
      payer: 'Rahul',
      currencySymbol: '₹',
      language: 'en-IN',
    );
    expect(
        english, 'You have received 500 rupees from Rahul in your Google Pay account');

    final hindi = service.buildAnnouncementText(
      amount: 500.0,
      source: 'Google Pay',
      payer: 'Rahul',
      currencySymbol: '₹',
      language: 'hi-IN',
    );
    expect(
        hindi, 'Aapko apne Google Pay account mein Rahul se 500 rupees prapt hue');
  });

  test('Payment date matching logic test', () {
    final p1 = Payment(
      id: 1,
      amount: 100,
      source: 'Google Pay',
      payer: 'User 1',
      dateTime: '2026-11-10T14:30:00.000',
    );
    final p2 = Payment(
      id: 2,
      amount: 200,
      source: 'PhonePe',
      payer: 'User 2',
      dateTime: '2026-11-12T09:15:00.000',
    );

    bool matchesDate(String dateTimeStr, String targetYmd) {
      final dateOnly = dateTimeStr.contains('T')
          ? dateTimeStr.split('T')[0]
          : dateTimeStr.split(' ')[0];
      return dateOnly.trim() == targetYmd.trim();
    }

    expect(matchesDate(p1.dateTime, '2026-11-10'), isTrue);
    expect(matchesDate(p1.dateTime, '2026-11-12'), isFalse);
    expect(matchesDate(p2.dateTime, '2026-11-12'), isTrue);
    expect(matchesDate(p2.dateTime, '2026-11-10'), isFalse);
  });

  test('LegalDocumentScreen types test', () {
    expect(LegalDocType.values.length, 3);
    expect(LegalDocType.values.contains(LegalDocType.privacyPolicy), isTrue);
    expect(LegalDocType.values.contains(LegalDocType.termsAndConditions), isTrue);
    expect(LegalDocType.values.contains(LegalDocType.smsPermissionDisclosure), isTrue);
  });
}

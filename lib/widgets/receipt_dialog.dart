import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:payment_tracker_app/Models/payment.dart';
import 'package:payment_tracker_app/Invoices/invoice_service.dart';
import 'package:payment_tracker_app/theme/app_theme.dart';

class ReceiptDialog extends StatelessWidget {
  final Payment payment;
  final String currencySymbol;
  final String businessName;
  final VoidCallback? onDelete;

  const ReceiptDialog({
    super.key,
    required this.payment,
    this.currencySymbol = '₹',
    this.businessName = 'Payment Tracker',
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final currencyFormatter = NumberFormat.currency(
      locale: 'en_IN',
      symbol: currencySymbol,
      decimalDigits: 2,
    );

    DateTime? dt;
    try {
      dt = DateTime.parse(payment.dateTime);
    } catch (_) {}

    final formattedDate =
        dt != null ? DateFormat('dd MMMM yyyy').format(dt) : payment.dateTime;
    final formattedTime =
        dt != null ? DateFormat('hh:mm:ss a').format(dt) : '';
    final sourceColor = AppTheme.getSourceColor(payment.source);

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      backgroundColor: isDark ? const Color(0xFF131C2E) : Colors.white,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Success badge
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppTheme.primaryGreen.withValues(alpha: 0.12),
                ),
                child: const Icon(
                  Icons.check_circle_rounded,
                  color: AppTheme.primaryGreen,
                  size: 40,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                businessName,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: isDark ? Colors.white60 : Colors.black54,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Payment Received',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Receipt #${payment.id > 0 ? payment.id.toString().padLeft(6, '0') : 'NEW'}',
                style: const TextStyle(
                  fontSize: 12,
                  color: Colors.grey,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 18),

              // Large Amount
              Text(
                currencyFormatter.format(payment.amount),
                style: const TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.primaryGreen,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 20),

              const Divider(),
              const SizedBox(height: 12),

              // Details rows
              _buildDetailRow(
                'Customer / Payer',
                payment.payer.isEmpty ? 'Walk-in Customer' : payment.payer,
              ),
              const SizedBox(height: 10),
              _buildDetailRow(
                'Payment Mode',
                payment.source.toUpperCase(),
                badgeColor: sourceColor,
              ),
              const SizedBox(height: 10),
              _buildDetailRow('Date', formattedDate),
              if (formattedTime.isNotEmpty) ...[
                const SizedBox(height: 10),
                _buildDetailRow('Time', formattedTime),
              ],
              if (payment.invoiceId != null &&
                  payment.invoiceId!.isNotEmpty) ...[
                const SizedBox(height: 10),
                _buildDetailRow('Reference / UPI Ref', payment.invoiceId!),
              ],
              const SizedBox(height: 10),
              _buildDetailRow(
                'Status',
                'SUCCESS',
                badgeColor: AppTheme.primaryGreen,
              ),

              const SizedBox(height: 24),

              // Action buttons: Share, Copy, Close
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
                      onPressed: () {
                        final textReceipt = InvoiceService().generateTextInvoice(
                          payment,
                          businessName: businessName,
                          currencySymbol: currencySymbol,
                        );
                        Clipboard.setData(ClipboardData(text: textReceipt));
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Receipt copied to clipboard!'),
                            duration: Duration(seconds: 2),
                          ),
                        );
                      },
                      icon: const Icon(Icons.copy_rounded, size: 16),
                      label: const Text('Copy'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: AppTheme.primaryGreen,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: () {
                        InvoiceService().shareReceipt(
                          payment,
                          businessName: businessName,
                          currencySymbol: currencySymbol,
                        );
                      },
                      icon: const Icon(Icons.share_rounded, size: 16),
                      label: const Text('Share'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Close'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value, {Color? badgeColor}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 13,
            color: Colors.grey,
            fontWeight: FontWeight.w500,
          ),
        ),
        if (badgeColor != null)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: badgeColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              value,
              style: TextStyle(
                color: badgeColor,
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
          )
        else
          Text(
            value,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
      ],
    );
  }
}

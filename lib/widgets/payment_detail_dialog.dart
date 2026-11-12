import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:payment_tracker_app/Models/payment.dart';
import 'package:payment_tracker_app/Services/pdf_service.dart';
import 'package:payment_tracker_app/Services/preferences_service.dart';
import 'package:payment_tracker_app/theme/app_theme.dart';

class PaymentDetailDialog extends StatefulWidget {
  final Payment payment;
  final VoidCallback onDelete;

  const PaymentDetailDialog({
    super.key,
    required this.payment,
    required this.onDelete,
  });

  static void show(BuildContext context, {required Payment payment, required VoidCallback onDelete}) {
    showDialog(
      context: context,
      builder: (_) => PaymentDetailDialog(
        payment: payment,
        onDelete: onDelete,
      ),
    );
  }

  @override
  State<PaymentDetailDialog> createState() => _PaymentDetailDialogState();
}

class _PaymentDetailDialogState extends State<PaymentDetailDialog> {
  bool _isGeneratingPdf = false;
  File? _generatedPdf;

  static final DateFormat _detailDateFormat =
      DateFormat('dd MMM yyyy, hh:mm a');

  String get _formattedDateTime {
    try {
      final dt = DateTime.parse(widget.payment.dateTime);
      return _detailDateFormat.format(dt);
    } catch (_) {
      return widget.payment.dateTime;
    }
  }

  Future<void> _downloadPdf() async {
    setState(() => _isGeneratingPdf = true);
    try {
      final profile = await PreferencesService().getProfile();
      final file = await PdfService().generateReceiptPdf(
        payment: widget.payment,
        profile: profile,
      );
      setState(() {
        _generatedPdf = file;
        _isGeneratingPdf = false;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle_rounded, color: Colors.white, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Receipt PDF saved to ${file.path.split(Platform.pathSeparator).last}',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            backgroundColor: AppTheme.primaryDark,
            behavior: SnackBarBehavior.floating,
            action: SnackBarAction(
              label: 'Share',
              textColor: Colors.white,
              onPressed: () {
                PdfService().sharePdf(file, subject: 'Payment Receipt #${widget.payment.id}');
              },
            ),
          ),
        );
      }
    } catch (e) {
      setState(() => _isGeneratingPdf = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to generate PDF: $e')),
        );
      }
    }
  }

  Future<void> _sharePdf() async {
    setState(() => _isGeneratingPdf = true);
    try {
      final profile = await PreferencesService().getProfile();
      final file = _generatedPdf ??
          await PdfService().generateReceiptPdf(
            payment: widget.payment,
            profile: profile,
          );
      setState(() {
        _generatedPdf = file;
        _isGeneratingPdf = false;
      });
      await PdfService().sharePdf(file, subject: 'Receipt for ₹${widget.payment.amount}');
    } catch (e) {
      setState(() => _isGeneratingPdf = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Share failed: $e')),
        );
      }
    }
  }

  void _copyDetails() {
    final text = '''
==============================
PAYMENT RECEIPT
==============================
Receipt ID : #${widget.payment.id.toString().padLeft(5, '0')}
Amount     : ₹${widget.payment.amount.toStringAsFixed(2)}
Payer      : ${widget.payment.payer.isEmpty ? 'Unknown' : widget.payment.payer}
Channel    : ${widget.payment.source.toUpperCase()}
Date & Time: $_formattedDateTime
Ref ID     : ${widget.payment.invoiceId ?? 'N/A'}
Status     : Confirmed
==============================
''';
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Receipt copied to clipboard'),
        behavior: SnackBarBehavior.floating,
        duration: Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final sourceColor = AppTheme.getSourceColor(widget.payment.source);
    final sourceIcon = AppTheme.getSourceIcon(widget.payment.source);
    final currencyFormatter = NumberFormat.currency(
      locale: 'en_IN',
      symbol: '₹',
      decimalDigits: 2,
    );

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      backgroundColor: isDark ? const Color(0xFF131C2E) : Colors.white,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: Padding(
          padding: const EdgeInsets.all(22.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Header row
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryGreen.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.check_circle_rounded,
                            size: 14, color: AppTheme.primaryGreen),
                        SizedBox(width: 6),
                        Text(
                          'PAYMENT VERIFIED',
                          style: TextStyle(
                            color: AppTheme.primaryGreen,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, size: 20),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Large Amount
              Text(
                currencyFormatter.format(widget.payment.amount),
                style: const TextStyle(
                  fontSize: 34,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                  color: AppTheme.primaryGreen,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Transaction #${widget.payment.id.toString().padLeft(6, '0')}',
                style: TextStyle(
                  fontSize: 12,
                  color: isDark ? Colors.white54 : Colors.black45,
                ),
              ),
              const SizedBox(height: 18),
              const Divider(),
              const SizedBox(height: 12),

              // Payer info
              _buildInfoRow(
                icon: Icons.person_outline_rounded,
                label: 'Payer / Customer',
                value: widget.payment.payer.isEmpty ? 'Unknown' : widget.payment.payer,
                isDark: isDark,
              ),
              const SizedBox(height: 12),

              // Channel
              _buildInfoRow(
                icon: sourceIcon,
                label: 'Payment Mode',
                value: widget.payment.source.toUpperCase(),
                valueColor: sourceColor,
                isDark: isDark,
              ),
              const SizedBox(height: 12),

              // Date & Time
              _buildInfoRow(
                icon: Icons.schedule_rounded,
                label: 'Date & Time',
                value: _formattedDateTime,
                isDark: isDark,
              ),
              const SizedBox(height: 12),

              // Reference / Invoice
              if (widget.payment.invoiceId != null &&
                  widget.payment.invoiceId!.isNotEmpty) ...[
                _buildInfoRow(
                  icon: Icons.receipt_outlined,
                  label: 'Reference / Note',
                  value: widget.payment.invoiceId!,
                  isDark: isDark,
                ),
                const SizedBox(height: 12),
              ],

              const SizedBox(height: 12),
              const Divider(),
              const SizedBox(height: 14),

              // Action buttons row
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      onPressed: _isGeneratingPdf ? null : _downloadPdf,
                      icon: _isGeneratingPdf
                          ? const SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.picture_as_pdf_rounded, size: 16),
                      label: const Text('Save PDF', style: TextStyle(fontSize: 13)),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      onPressed: _isGeneratingPdf ? null : _sharePdf,
                      icon: const Icon(Icons.share_rounded, size: 16),
                      label: const Text('Share Receipt', style: TextStyle(fontSize: 13)),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),

              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  TextButton.icon(
                    onPressed: _copyDetails,
                    icon: const Icon(Icons.copy_rounded, size: 14),
                    label: const Text('Copy Details', style: TextStyle(fontSize: 12)),
                  ),
                  TextButton.icon(
                    style: TextButton.styleFrom(foregroundColor: Colors.redAccent),
                    onPressed: () async {
                      final confirmed = await showDialog<bool>(
                        context: context,
                        builder: (c) => AlertDialog(
                          title: const Text('Delete Transaction?'),
                          content: const Text(
                              'This action will permanently remove this record from your ledger.'),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.of(c).pop(false),
                              child: const Text('Cancel'),
                            ),
                            FilledButton(
                              style: FilledButton.styleFrom(
                                  backgroundColor: Colors.redAccent),
                              onPressed: () => Navigator.of(c).pop(true),
                              child: const Text('Delete'),
                            ),
                          ],
                        ),
                      );
                      if (confirmed == true && context.mounted) {
                        Navigator.of(context).pop();
                        widget.onDelete();
                      }
                    },
                    icon: const Icon(Icons.delete_outline_rounded, size: 14),
                    label: const Text('Delete', style: TextStyle(fontSize: 12)),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInfoRow({
    required IconData icon,
    required String label,
    required String value,
    Color? valueColor,
    required bool isDark,
  }) {
    return Row(
      children: [
        Icon(icon, size: 18, color: isDark ? Colors.white60 : Colors.black45),
        const SizedBox(width: 10),
        Text(
          label,
          style: TextStyle(
            fontSize: 13,
            color: isDark ? Colors.white60 : Colors.black54,
          ),
        ),
        const Spacer(),
        Text(
          value,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: valueColor,
          ),
        ),
      ],
    );
  }
}

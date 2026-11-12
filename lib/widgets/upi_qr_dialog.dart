import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';
import 'package:payment_tracker_app/Models/user_profile.dart';
import 'package:payment_tracker_app/Services/preferences_service.dart';
import 'package:payment_tracker_app/theme/app_theme.dart';

class UpiQrDialog extends StatefulWidget {
  final UserProfile profile;
  final VoidCallback onProfileUpdated;

  const UpiQrDialog({
    super.key,
    required this.profile,
    required this.onProfileUpdated,
  });

  static Future<void> show(
    BuildContext context, {
    required UserProfile profile,
    required VoidCallback onProfileUpdated,
  }) {
    return showDialog(
      context: context,
      builder: (ctx) => UpiQrDialog(
        profile: profile,
        onProfileUpdated: onProfileUpdated,
      ),
    );
  }

  @override
  State<UpiQrDialog> createState() => _UpiQrDialogState();
}

class _UpiQrDialogState extends State<UpiQrDialog> {
  final TextEditingController _amountController = TextEditingController();
  late UserProfile _currentProfile;
  double? _customAmount;

  @override
  void initState() {
    super.initState();
    _currentProfile = widget.profile;
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  String get _upiUri {
    final vpa = _currentProfile.upiId.trim();
    if (vpa.isEmpty) return '';
    final name = Uri.encodeComponent(
      _currentProfile.businessName.trim().isEmpty
          ? 'Merchant'
          : _currentProfile.businessName.trim(),
    );

    String uri = 'upi://pay?pa=$vpa&pn=$name&cu=INR';

    if (_customAmount != null && _customAmount! > 0) {
      uri += '&am=${_customAmount!.toStringAsFixed(2)}';
    }

    return uri;
  }

  void _showEditUpiDialog() {
    final upiCtrl = TextEditingController(text: _currentProfile.upiId);
    final businessCtrl =
        TextEditingController(text: _currentProfile.businessName);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Update UPI ID (VPA)'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: businessCtrl,
              decoration: const InputDecoration(
                labelText: 'Business / Display Name',
                prefixIcon: Icon(Icons.storefront_rounded),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: upiCtrl,
              decoration: const InputDecoration(
                labelText: 'UPI ID / VPA',
                hintText: 'e.g. mobile@paytm, name@okhdfcbank',
                prefixIcon: Icon(Icons.qr_code_rounded),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
                backgroundColor: AppTheme.primaryGreen),
            onPressed: () async {
              final newUpi = upiCtrl.text.trim();
              final newName = businessCtrl.text.trim();
              if (newUpi.isNotEmpty) {
                final updated = _currentProfile.copyWith(
                  upiId: newUpi,
                  businessName:
                      newName.isEmpty ? _currentProfile.businessName : newName,
                );
                await PreferencesService().saveProfile(updated);
                setState(() => _currentProfile = updated);
                widget.onProfileUpdated();
              }
              if (ctx.mounted) Navigator.of(ctx).pop();
            },
            child: const Text('Save UPI ID'),
          ),
        ],
      ),
    );
  }

  void _shareUpiLink() {
    final vpa = _currentProfile.upiId;
    final bName = _currentProfile.businessName;
    final amtStr = _customAmount != null && _customAmount! > 0
        ? ' of ₹${_customAmount!.toStringAsFixed(2)}'
        : '';

    final text =
        'Pay $bName$amtStr using any UPI App (Google Pay, PhonePe, Paytm, BHIM)\n\n'
        'UPI ID: $vpa\n'
        'Payment Link: $_upiUri';

    SharePlus.instance.share(
      ShareParams(
        text: text,
        subject: 'Pay $bName via UPI',
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final hasUpi = _currentProfile.upiId.trim().isNotEmpty;
    final vpa = hasUpi ? _currentProfile.upiId.trim() : 'No UPI ID Added';

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      backgroundColor: isDark ? const Color(0xFF131C2E) : Colors.white,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: Padding(
          padding: const EdgeInsets.all(22.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppTheme.primaryGreen.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.qr_code_scanner_rounded,
                          color: AppTheme.primaryGreen,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 10),
                      const Text(
                        'Accept Payment',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Business Name & Tagline
              Text(
                _currentProfile.businessName.isEmpty
                    ? 'Merchant QR'
                    : _currentProfile.businessName,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Scan and pay with any UPI App',
                style: TextStyle(fontSize: 12, color: Colors.grey),
              ),
              const SizedBox(height: 16),

              // UPI QR Code Container or Setup Prompt
              if (hasUpi)
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: const Color(0xFFE2E8F0), width: 1.5),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.06),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      QrImageView(
                        data: _upiUri,
                        version: QrVersions.auto,
                        size: 200.0,
                        backgroundColor: Colors.white,
                        eyeStyle: const QrEyeStyle(
                          eyeShape: QrEyeShape.square,
                          color: Color(0xFF0F172A),
                        ),
                        dataModuleStyle: const QrDataModuleStyle(
                          dataModuleShape: QrDataModuleShape.square,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                      const SizedBox(height: 10),
                      // UPI Supported Badges
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          _UpiBrandBadge(label: 'GPay', color: AppTheme.gpayColor),
                          const SizedBox(width: 6),
                          _UpiBrandBadge(
                              label: 'PhonePe', color: AppTheme.phonePeColor),
                          const SizedBox(width: 6),
                          _UpiBrandBadge(label: 'Paytm', color: AppTheme.paytmColor),
                          const SizedBox(width: 6),
                          _UpiBrandBadge(label: 'BHIM', color: const Color(0xFF00796B)),
                        ],
                      ),
                    ],
                  ),
                )
              else
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF1A2436) : const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: isDark ? const Color(0xFF334155) : const Color(0xFFCBD5E1),
                    ),
                  ),
                  child: Column(
                    children: [
                      const Icon(
                        Icons.qr_code_2_rounded,
                        size: 48,
                        color: Colors.grey,
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'No Business UPI ID Set',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Add your merchant UPI ID to automatically generate a scan-and-pay QR code for customers.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12,
                          color: isDark ? Colors.white60 : Colors.black54,
                        ),
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.primaryGreen,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: _showEditUpiDialog,
                        icon: const Icon(Icons.add_rounded, size: 16),
                        label: const Text('Add Business UPI ID'),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 14),

              // UPI ID Pill with Copy button
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFF0F172A)
                      : const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isDark
                        ? const Color(0xFF1E293B)
                        : const Color(0xFFE2E8F0),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.alternate_email_rounded,
                        size: 16, color: Colors.grey),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        vpa,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (hasUpi)
                      IconButton(
                        icon: const Icon(Icons.copy_rounded, size: 16),
                        tooltip: 'Copy UPI ID',
                        visualDensity: VisualDensity.compact,
                        onPressed: () {
                          Clipboard.setData(ClipboardData(text: vpa));
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('UPI ID copied to clipboard'),
                              duration: Duration(seconds: 2),
                            ),
                          );
                        },
                      ),
                    IconButton(
                      icon: const Icon(Icons.edit_outlined, size: 16),
                      tooltip: 'Change UPI ID',
                      visualDensity: VisualDensity.compact,
                      onPressed: _showEditUpiDialog,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Optional Custom Amount input
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _amountController,
                      keyboardType: const TextInputType.numberWithOptions(
                          decimal: true),
                      style: const TextStyle(fontSize: 13),
                      decoration: const InputDecoration(
                        isDense: true,
                        prefixText: '₹ ',
                        hintText: 'Enter specific amount (optional)',
                        contentPadding:
                            EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      ),
                      onChanged: (val) {
                        setState(() {
                          final parsed = double.tryParse(val.trim());
                          _customAmount =
                              (parsed != null && parsed > 0) ? parsed : null;
                        });
                      },
                    ),
                  ),
                  if (_customAmount != null) ...[
                    const SizedBox(width: 8),
                    IconButton(
                      icon: const Icon(Icons.clear_rounded, size: 18),
                      onPressed: () {
                        _amountController.clear();
                        setState(() => _customAmount = null);
                      },
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 16),

              // Action buttons: Share & Done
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
                      onPressed: _shareUpiLink,
                      icon: const Icon(Icons.share_rounded, size: 16),
                      label: const Text('Share QR / Link'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: AppTheme.primaryGreen,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Done'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _UpiBrandBadge extends StatelessWidget {
  final String label;
  final Color color;

  const _UpiBrandBadge({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 9,
          fontWeight: FontWeight.bold,
          color: color,
        ),
      ),
    );
  }
}

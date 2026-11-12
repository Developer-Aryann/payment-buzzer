import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:share_plus/share_plus.dart';
import 'package:payment_tracker_app/Services/database_service.dart';
import 'package:payment_tracker_app/Services/sms_tracker_service.dart';
import 'package:payment_tracker_app/theme/app_theme.dart';

class SettingsSheet extends StatefulWidget {
  final String currentBusinessName;
  final String currentCurrency;
  final double currentDailyGoal;
  final bool currentAutoTrack;
  final Function(String businessName, String currency, double dailyGoal, bool autoTrack) onSettingsChanged;
  final VoidCallback onDataReset;

  const SettingsSheet({
    super.key,
    required this.currentBusinessName,
    required this.currentCurrency,
    required this.currentDailyGoal,
    required this.currentAutoTrack,
    required this.onSettingsChanged,
    required this.onDataReset,
  });

  @override
  State<SettingsSheet> createState() => _SettingsSheetState();
}

class _SettingsSheetState extends State<SettingsSheet> {
  late TextEditingController _businessNameController;
  late TextEditingController _dailyGoalController;
  late String _selectedCurrency;
  late bool _autoTrack;

  final List<String> _currencies = ['₹', '\$', '€', '£', '¥', 'AED'];

  @override
  void initState() {
    super.initState();
    _businessNameController =
        TextEditingController(text: widget.currentBusinessName);
    _dailyGoalController = TextEditingController(
      text: widget.currentDailyGoal > 0
          ? widget.currentDailyGoal.toStringAsFixed(0)
          : '5000',
    );
    _selectedCurrency = widget.currentCurrency;
    _autoTrack = widget.currentAutoTrack;
  }

  @override
  void dispose() {
    _businessNameController.dispose();
    _dailyGoalController.dispose();
    super.dispose();
  }

  Future<void> _saveSettings() async {
    final prefs = await SharedPreferences.getInstance();
    final bName = _businessNameController.text.trim().isEmpty
        ? 'Payment Tracker'
        : _businessNameController.text.trim();
    final goal = double.tryParse(_dailyGoalController.text.trim()) ?? 5000.0;

    await prefs.setString('business_name', bName);
    await prefs.setString('currency_symbol', _selectedCurrency);
    await prefs.setDouble('daily_goal', goal);
    await prefs.setBool('auto_track', _autoTrack);

    SmsTrackerService().setAutoTrackEnabled(_autoTrack);

    widget.onSettingsChanged(bName, _selectedCurrency, goal, _autoTrack);
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  Future<void> _exportCsv() async {
    final payments = await DatabaseService().getAllPayments();
    if (payments.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No payments to export')),
      );
      return;
    }

    final buffer = StringBuffer();
    buffer.writeln('ID,Amount,Source,Payer,DateTime,InvoiceRef');
    for (final p in payments) {
      buffer.writeln(
        '${p.id},${p.amount},"${p.source}","${p.payer}","${p.dateTime}","${p.invoiceId ?? ''}"',
      );
    }

    await SharePlus.instance.share(
      ShareParams(
        text: buffer.toString(),
        subject:
            'payments_export_${DateTime.now().toIso8601String().substring(0, 10)}.csv',
      ),
    );
  }

  Future<void> _confirmClearAll() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Clear All Payments?'),
        content: const Text(
          'This will permanently delete all recorded payments from your device. This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Clear All'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await DatabaseService().clearAllPayments();
      widget.onDataReset();
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('All payments cleared successfully')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF131C2E) : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 16,
        bottom: bottomInset + 20,
      ),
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
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Row(
                  children: [
                    Icon(Icons.tune_rounded, color: AppTheme.primaryGreen),
                    SizedBox(width: 8),
                    Text(
                      'App Customization',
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
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Business / Store Name
            TextFormField(
              controller: _businessNameController,
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.storefront_rounded),
                labelText: 'Business / Shop / App Name',
                hintText: 'e.g. Ramesh General Store',
              ),
            ),
            const SizedBox(height: 16),

            // Currency Selector
            const Text(
              'Preferred Currency',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Colors.grey,
              ),
            ),
            const SizedBox(height: 8),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: _currencies.map((curr) {
                  final isSelected = _selectedCurrency == curr;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(
                        curr,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight:
                              isSelected ? FontWeight.bold : FontWeight.normal,
                          color: isSelected ? Colors.white : null,
                        ),
                      ),
                      selected: isSelected,
                      selectedColor: AppTheme.primaryGreen,
                      onSelected: (selected) {
                        if (selected) {
                          setState(() => _selectedCurrency = curr);
                        }
                      },
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 16),

            // Daily Target Goal
            TextFormField(
              controller: _dailyGoalController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.flag_rounded),
                prefixText: '$_selectedCurrency ',
                labelText: 'Daily Collection Target Goal',
                hintText: '5000',
              ),
            ),
            const SizedBox(height: 16),

            // Auto-track Switch
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text(
                'Automatic SMS Tracking',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
              ),
              subtitle: const Text(
                'Parse bank and UPI credit SMS in real time',
                style: TextStyle(fontSize: 12, color: Colors.grey),
              ),
              value: _autoTrack,
              activeThumbColor: AppTheme.primaryGreen,
              onChanged: (val) => setState(() => _autoTrack = val),
            ),
            const Divider(),

            // Data actions: Export CSV and Clear Data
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
                    onPressed: _exportCsv,
                    icon: const Icon(Icons.download_rounded, size: 16),
                    label: const Text('Export CSV'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.redAccent,
                      side: const BorderSide(color: Colors.redAccent),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: _confirmClearAll,
                    icon: const Icon(Icons.delete_sweep_rounded, size: 16),
                    label: const Text('Clear All'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Save Settings Button
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: AppTheme.primaryGreen,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: _saveSettings,
              icon: const Icon(Icons.check_rounded),
              label: const Text('Apply & Save Settings'),
            ),
          ],
        ),
      ),
    );
  }
}

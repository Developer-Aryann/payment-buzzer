import 'package:flutter/material.dart';
import 'package:payment_tracker_app/Models/user_profile.dart';
import 'package:payment_tracker_app/theme/app_theme.dart';

class EditProfileDialog extends StatefulWidget {
  final UserProfile profile;
  final Function(UserProfile updated) onSave;

  const EditProfileDialog({
    super.key,
    required this.profile,
    required this.onSave,
  });

  static Future<void> show(
    BuildContext context, {
    required UserProfile profile,
    required Function(UserProfile updated) onSave,
  }) {
    return showDialog(
      context: context,
      barrierDismissible: true,
      builder: (_) => EditProfileDialog(
        profile: profile,
        onSave: onSave,
      ),
    );
  }

  @override
  State<EditProfileDialog> createState() => _EditProfileDialogState();
}

class _EditProfileDialogState extends State<EditProfileDialog> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _businessCtrl;
  late TextEditingController _businessProfileCtrl;
  late TextEditingController _ownerCtrl;
  late TextEditingController _upiCtrl;
  late TextEditingController _phoneCtrl;
  late String _currencySymbol;

  final List<String> _currencies = ['₹', '\$', '€', '£'];

  final List<String> _commonCategories = [
    'Retail & Grocery (Kirana)',
    'Restaurant, Cafe & Food',
    'Clothing & Fashion',
    'Electronics & Mobile',
    'Pharmacy & Healthcare',
    'Services & Freelancing',
    'General Store & Others',
  ];

  @override
  void initState() {
    super.initState();
    _businessCtrl = TextEditingController(text: widget.profile.businessName);
    _businessProfileCtrl =
        TextEditingController(text: widget.profile.businessProfile);
    _ownerCtrl = TextEditingController(text: widget.profile.ownerName);
    _upiCtrl = TextEditingController(text: widget.profile.upiId);
    _phoneCtrl = TextEditingController(text: widget.profile.phoneNumber);
    _currencySymbol = widget.profile.currencySymbol.isNotEmpty
        ? widget.profile.currencySymbol
        : '₹';
  }

  @override
  void dispose() {
    _businessCtrl.dispose();
    _businessProfileCtrl.dispose();
    _ownerCtrl.dispose();
    _upiCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;

    final updated = widget.profile.copyWith(
      businessName: _businessCtrl.text.trim(),
      businessProfile: _businessProfileCtrl.text.trim(),
      ownerName: _ownerCtrl.text.trim(),
      upiId: _upiCtrl.text.trim(),
      phoneNumber: _phoneCtrl.text.trim(),
      currencySymbol: _currencySymbol,
    );

    widget.onSave(updated);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      backgroundColor: isDark ? const Color(0xFF131C2E) : Colors.white,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Padding(
            padding: const EdgeInsets.all(22.0),
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Header Row with Title and prominent 'X' button
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppTheme.primaryGreen.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.storefront_rounded,
                          color: AppTheme.primaryGreen,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Merchant Profile',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                letterSpacing: -0.3,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Details for receipts, soundbox & reports',
                              style: TextStyle(
                                fontSize: 12,
                                color: isDark ? Colors.white60 : Colors.black45,
                              ),
                            ),
                          ],
                        ),
                      ),
                      // Close Button
                      InkWell(
                        onTap: () => Navigator.of(context).pop(),
                        borderRadius: BorderRadius.circular(20),
                        child: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: isDark
                                ? const Color(0xFF1E293B)
                                : const Color(0xFFF1F5F9),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.close_rounded,
                            size: 18,
                            color: isDark ? Colors.white70 : Colors.black54,
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 20),
                  const Divider(),
                  const SizedBox(height: 16),

                  // Business Name Field
                  TextFormField(
                    controller: _businessCtrl,
                    textCapitalization: TextCapitalization.words,
                    decoration: InputDecoration(
                      labelText: 'Business / Store Name *',
                      hintText: 'e.g. Sri Balaji Enterprises',
                      prefixIcon: const Icon(Icons.business_rounded, size: 20),
                      filled: true,
                      fillColor: isDark
                          ? const Color(0xFF1A2436)
                          : const Color(0xFFF8FAFC),
                    ),
                    validator: (val) {
                      if (val == null || val.trim().isEmpty) {
                        return 'Please enter business name';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),

                  // Business Profile / Category
                  TextFormField(
                    controller: _businessProfileCtrl,
                    textCapitalization: TextCapitalization.words,
                    decoration: InputDecoration(
                      labelText: 'Business Profile / Category',
                      hintText: 'e.g. Retail & Grocery, Food, Electronics',
                      prefixIcon: const Icon(Icons.category_rounded, size: 20),
                      suffixIcon: PopupMenuButton<String>(
                        icon: const Icon(Icons.arrow_drop_down_rounded),
                        onSelected: (val) {
                          setState(() => _businessProfileCtrl.text = val);
                        },
                        itemBuilder: (ctx) => _commonCategories
                            .map((cat) => PopupMenuItem(
                                  value: cat,
                                  child: Text(cat, style: const TextStyle(fontSize: 13)),
                                ))
                            .toList(),
                      ),
                      filled: true,
                      fillColor: isDark
                          ? const Color(0xFF1A2436)
                          : const Color(0xFFF8FAFC),
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Business UPI ID (VPA) Field
                  TextFormField(
                    controller: _upiCtrl,
                    keyboardType: TextInputType.emailAddress,
                    decoration: InputDecoration(
                      labelText: 'Business UPI ID (VPA)',
                      hintText: 'e.g. storename@okaxis, 9876543210@paytm',
                      prefixIcon: const Icon(Icons.qr_code_2_rounded, size: 20),
                      filled: true,
                      fillColor: isDark
                          ? const Color(0xFF1A2436)
                          : const Color(0xFFF8FAFC),
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Owner / Proprietor Name Field
                  TextFormField(
                    controller: _ownerCtrl,
                    textCapitalization: TextCapitalization.words,
                    decoration: InputDecoration(
                      labelText: 'Proprietor / Owner Name',
                      hintText: 'e.g. Ramesh Sharma',
                      prefixIcon: const Icon(Icons.person_outline_rounded, size: 20),
                      filled: true,
                      fillColor: isDark
                          ? const Color(0xFF1A2436)
                          : const Color(0xFFF8FAFC),
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Phone Number Field
                  TextFormField(
                    controller: _phoneCtrl,
                    keyboardType: TextInputType.phone,
                    decoration: InputDecoration(
                      labelText: 'Contact Phone Number',
                      hintText: 'e.g. +91 9876543210',
                      prefixIcon: const Icon(Icons.phone_iphone_rounded, size: 20),
                      filled: true,
                      fillColor: isDark
                          ? const Color(0xFF1A2436)
                          : const Color(0xFFF8FAFC),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Currency Symbol Selector
                  Text(
                    'Currency Symbol',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: isDark ? Colors.white70 : Colors.black54,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: _currencies.map((curr) {
                      final isSelected = _currencySymbol == curr;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8.0),
                        child: ChoiceChip(
                          label: Text(
                            curr == '₹'
                                ? '₹ (INR)'
                                : curr == '\$'
                                    ? '\$ (USD)'
                                    : curr == '€'
                                        ? '€ (EUR)'
                                        : '£ (GBP)',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                              color: isSelected ? Colors.white : null,
                            ),
                          ),
                          selected: isSelected,
                          selectedColor: AppTheme.primaryGreen,
                          onSelected: (val) {
                            if (val) setState(() => _currencySymbol = curr);
                          },
                        ),
                      );
                    }).toList(),
                  ),

                  const SizedBox(height: 24),
                  const Divider(),
                  const SizedBox(height: 16),

                  // Action Buttons (Cancel & Save Changes)
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          onPressed: () => Navigator.of(context).pop(),
                          child: const Text('Cancel'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.primaryGreen,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          onPressed: _save,
                          icon: const Icon(Icons.check_rounded, size: 18),
                          label: const Text(
                            'Save Changes',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

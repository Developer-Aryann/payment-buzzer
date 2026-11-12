import 'dart:async';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:payment_tracker_app/Models/payment.dart';
import 'package:payment_tracker_app/Models/user_profile.dart';
import 'package:payment_tracker_app/Services/database_service.dart';
import 'package:payment_tracker_app/Services/preferences_service.dart';
import 'package:payment_tracker_app/Services/sms_tracker_service.dart';
import 'package:payment_tracker_app/Services/voice_service.dart';
import 'package:payment_tracker_app/theme/app_theme.dart';
import 'package:payment_tracker_app/widgets/permission_banner.dart';
import 'package:payment_tracker_app/widgets/summary_card.dart';
import 'package:payment_tracker_app/widgets/payment_tile.dart';
import 'package:payment_tracker_app/widgets/add_payment_sheet.dart';
import 'package:payment_tracker_app/widgets/payment_detail_dialog.dart';
import 'package:payment_tracker_app/widgets/upi_qr_dialog.dart';

class DashboardTab extends StatefulWidget {
  final VoidCallback onToggleTheme;
  final ThemeMode currentThemeMode;

  const DashboardTab({
    super.key,
    required this.onToggleTheme,
    required this.currentThemeMode,
  });

  @override
  State<DashboardTab> createState() => _DashboardTabState();
}

class _DashboardTabState extends State<DashboardTab> with WidgetsBindingObserver {
  final DatabaseService _db = DatabaseService();
  StreamSubscription<Payment>? _paymentSubscription;
  Timer? _searchDebounce;

  List<Payment> _allPayments = [];
  List<Payment> _filteredPaymentsList = [];
  int _selectedDayTransactionsCount = 0;
  double _dayTotal = 0.0;
  double _overallTotal = 0.0;
  bool _isLoading = true;

  bool _isSmsGranted = true;
  bool _isNotificationGranted = true;
  bool _isBackgroundGranted = true;
  bool _isNotificationListenerActive = true;
  UserProfile _userProfile = const UserProfile();

  String _selectedDate = _getTodayDateString();
  bool _isDateFilterActive = true;
  String _selectedSourceFilter = 'All';
  String _searchQuery = '';
  bool _isSearching = false;

  final TextEditingController _searchController = TextEditingController();

  static final DateFormat _dateFormat = DateFormat('dd MMM yyyy');

  static String _getTodayDateString() {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _checkPermissions();
    _purgeDemoAndRefresh();

    // Listen to real-time incoming SMS payments from service
    _paymentSubscription = SmsTrackerService().onNewPayment.listen((payment) {
      _refreshData();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle_rounded,
                    color: Colors.white, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Auto-detected: ₹${payment.amount} from ${payment.payer}',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
            backgroundColor: AppTheme.primaryDark,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkPermissions();
      _refreshData();
    }
  }

  Future<void> _checkPermissions() async {
    final results = await Future.wait([
      SmsTrackerService().checkPermissionStatuses(),
      PreferencesService().getProfile(),
    ]);
    final status = results[0] as Map<String, bool>;
    final profile = results[1] as UserProfile;
    if (!mounted) return;
    setState(() {
      _isSmsGranted = status['sms'] ?? false;
      _isNotificationGranted = status['notification'] ?? false;
      _isBackgroundGranted = status['background'] ?? false;
      _isNotificationListenerActive = status['notificationListener'] ?? false;
      _userProfile = profile;
    });
  }

  Future<void> _requestPermissions() async {
    await SmsTrackerService().requestAllPermissions();
    await _checkPermissions();
  }

  void _showUpiQr() {
    UpiQrDialog.show(
      context,
      profile: _userProfile,
      onProfileUpdated: () async {
        final profile = await PreferencesService().getProfile();
        if (mounted) setState(() => _userProfile = profile);
      },
    );
  }

  Future<void> _purgeDemoAndRefresh() async {
    // Purge any pre-existing demo entries from previous mock setups
    await _db.removeDemoPayments();
    await _refreshData();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _paymentSubscription?.cancel();
    _searchDebounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _recalculateFiltered() {
    final targetDate = _selectedDate;
    final isDateFilter = _isDateFilterActive && targetDate.isNotEmpty;
    final sourceFilter = _selectedSourceFilter;
    final hasSourceFilter = sourceFilter != 'All';
    final query = _searchQuery.toLowerCase();
    final hasQuery = query.isNotEmpty;

    int dayCount = 0;
    final List<Payment> result = [];

    for (int i = 0; i < _allPayments.length; i++) {
      final payment = _allPayments[i];
      final isMatchingDate = payment.dateTime.startsWith(targetDate);
      if (isMatchingDate) {
        dayCount++;
      }

      if (isDateFilter && !isMatchingDate) {
        continue;
      }

      if (hasSourceFilter &&
          !payment.source.toLowerCase().contains(sourceFilter.toLowerCase())) {
        continue;
      }

      if (hasQuery) {
        final matchesPayer = payment.payer.toLowerCase().contains(query);
        final matchesSource = payment.source.toLowerCase().contains(query);
        final matchesAmount = payment.amount.toString().contains(query);
        final matchesRef = payment.invoiceId != null &&
            payment.invoiceId!.toLowerCase().contains(query);
        if (!matchesPayer && !matchesSource && !matchesAmount && !matchesRef) {
          continue;
        }
      }

      result.add(payment);
    }

    _filteredPaymentsList = result;
    _selectedDayTransactionsCount = dayCount;
  }

  Future<void> _refreshData() async {
    final results = await Future.wait([
      _db.getAllPayments(),
      _db.getDailyTotal(_selectedDate),
      _db.getTotalAmount(),
    ]);

    if (!mounted) return;
    setState(() {
      _allPayments = results[0] as List<Payment>;
      _dayTotal = results[1] as double;
      _overallTotal = results[2] as double;
      _isLoading = false;
      _recalculateFiltered();
    });
  }

  String get _formattedSelectedDate {
    if (_selectedDate == _getTodayDateString()) {
      return 'Today';
    }
    try {
      final dt = DateTime.parse(_selectedDate);
      return _dateFormat.format(dt);
    } catch (_) {
      return _selectedDate;
    }
  }

  String get _dateHeaderLabel {
    if (!_isDateFilterActive) {
      return 'All Transactions';
    }
    if (_selectedDate == _getTodayDateString()) {
      return "Today's Transactions";
    }
    try {
      final dt = DateTime.parse(_selectedDate);
      return '${_dateFormat.format(dt)} Transactions';
    } catch (_) {
      return '$_selectedDate Transactions';
    }
  }

  void _onSavePayment(Payment payment) async {
    final id = await _db.insertPayment(payment);
    final saved = Payment(
      id: id,
      amount: payment.amount,
      source: payment.source,
      payer: payment.payer,
      dateTime: payment.dateTime,
      invoiceId: payment.invoiceId,
    );
    await _refreshData();
    unawaited(VoiceService().announcePayment(saved));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Payment of ₹${payment.amount} recorded!'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  void _onDeletePayment(int id) async {
    await _db.deletePayment(id);
    await _refreshData();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Transaction deleted from ledger'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  void _openAddPaymentSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => AddPaymentSheet(onSave: _onSavePayment),
    );
  }

  void _showDetail(Payment payment) {
    PaymentDetailDialog.show(
      context,
      payment: payment,
      onDelete: () => _onDeletePayment(payment.id),
    );
  }

  Future<void> _pickDate() async {
    DateTime initial = DateTime.now();
    try {
      initial = DateTime.parse(_selectedDate);
    } catch (_) {}

    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );

    if (picked != null) {
      final dateStr =
          '${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
      setState(() {
        _selectedDate = dateStr;
        _isDateFilterActive = true;
        _recalculateFiltered();
      });
      _refreshData();
    }
  }

  void _resetToToday() {
    setState(() {
      _selectedDate = _getTodayDateString();
      _isDateFilterActive = true;
      _recalculateFiltered();
    });
    _refreshData();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final filtered = _filteredPaymentsList;
    final selectedDayTransactionsCount = _selectedDayTransactionsCount;

    return Scaffold(
      appBar: AppBar(
        title: _isSearching
            ? TextField(
                controller: _searchController,
                autofocus: true,
                decoration: const InputDecoration(
                  hintText: 'Search payer, amount, or ref...',
                  border: InputBorder.none,
                  filled: false,
                ),
                onChanged: (val) {
                  _searchDebounce?.cancel();
                  _searchDebounce =
                      Timer(const Duration(milliseconds: 150), () {
                    if (!mounted) return;
                    setState(() {
                      _searchQuery = val.trim();
                      _recalculateFiltered();
                    });
                  });
                },
              )
            : Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryGreen.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.account_balance_wallet_rounded,
                      color: AppTheme.primaryGreen,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 10),
                  const Text(
                    'Payment Tracker',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      letterSpacing: -0.2,
                    ),
                  ),
                ],
              ),
        actions: [
          IconButton(
            icon: const Icon(Icons.qr_code_2_rounded),
            tooltip: 'Accept Payment via UPI QR',
            onPressed: _showUpiQr,
          ),
          IconButton(
            icon:
                Icon(_isSearching ? Icons.close_rounded : Icons.search_rounded),
            onPressed: () {
              setState(() {
                if (_isSearching) {
                  _isSearching = false;
                  _searchQuery = '';
                  _searchController.clear();
                  _recalculateFiltered();
                } else {
                  _isSearching = true;
                }
              });
            },
          ),
          IconButton(
            icon: Icon(
              widget.currentThemeMode == ThemeMode.dark ||
                      (widget.currentThemeMode == ThemeMode.system && isDark)
                  ? Icons.light_mode_rounded
                  : Icons.dark_mode_rounded,
            ),
            tooltip: 'Toggle Theme',
            onPressed: widget.onToggleTheme,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _openAddPaymentSheet,
        backgroundColor: AppTheme.primaryGreen,
        foregroundColor: Colors.white,
        tooltip: 'Add Payment',
        child: const Icon(Icons.add_rounded, size: 28),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _refreshData,
              color: AppTheme.primaryGreen,
              child: CustomScrollView(
                physics: const BouncingScrollPhysics(
                    parent: AlwaysScrollableScrollPhysics()),
                slivers: [
                  // Compact Permission Warning Banner (Shown only if any permission is missing)
                  if (!(_isSmsGranted &&
                      _isNotificationGranted &&
                      _isBackgroundGranted &&
                      _isNotificationListenerActive))
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
                        child: PermissionBanner(
                          isSmsGranted: _isSmsGranted,
                          isNotificationGranted: _isNotificationGranted,
                          isBackgroundGranted: _isBackgroundGranted,
                          isNotificationListenerActive:
                              _isNotificationListenerActive,
                          onRequestPermissions: _requestPermissions,
                          onOpenSettings: () async {
                            await SmsTrackerService().openSettings();
                            await _checkPermissions();
                          },
                          onOpenNotificationListener: () async {
                            await SmsTrackerService()
                                .openNotificationListenerSettings();
                            await _checkPermissions();
                          },
                        ),
                      ),
                    ),

                  // Dashboard Hero Summary
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                      child: SummaryCard(
                        todayTotal: _dayTotal,
                        overallTotal: _overallTotal,
                        paymentCount: selectedDayTransactionsCount,
                        selectedDate: _selectedDate,
                        onSelectDate: _pickDate,
                        onResetToday: _resetToToday,
                      ),
                    ),
                  ),

                  // Filter Chips
                  SliverToBoxAdapter(
                    child: SizedBox(
                      height: 38,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        children: [
                          'All',
                          'Google Pay',
                          'PhonePe',
                          'Paytm',
                          'Bank',
                          'Cash',
                        ].map((source) {
                          final isSelected = _selectedSourceFilter == source;
                          return Padding(
                            padding: const EdgeInsets.only(right: 8.0),
                            child: FilterChip(
                              label: Text(source),
                              selected: isSelected,
                              showCheckmark: false,
                              selectedColor: AppTheme.primaryGreen,
                              labelStyle: TextStyle(
                                color: isSelected ? Colors.white : null,
                                fontWeight: isSelected
                                    ? FontWeight.bold
                                    : FontWeight.w500,
                                fontSize: 13,
                              ),
                              onSelected: (_) {
                                setState(() {
                                  _selectedSourceFilter = source;
                                  _recalculateFiltered();
                                });
                              },
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ),

                  // Header for Transactions with Date Filter status
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 18, 16, 8),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    '$_dateHeaderLabel (${filtered.length})',
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (_isDateFilterActive)
                            TextButton.icon(
                              onPressed: () {
                                setState(() {
                                  _isDateFilterActive = false;
                                  _recalculateFiltered();
                                });
                              },
                              icon: const Icon(Icons.clear_all_rounded,
                                  size: 16),
                              label: const Text('View All Dates',
                                  style: TextStyle(fontSize: 12)),
                              style: TextButton.styleFrom(
                                visualDensity: VisualDensity.compact,
                                foregroundColor: AppTheme.primaryGreen,
                              ),
                            )
                          else
                            TextButton.icon(
                              onPressed: () {
                                setState(() {
                                  _isDateFilterActive = true;
                                  _recalculateFiltered();
                                });
                              },
                              icon: const Icon(Icons.today_rounded, size: 16),
                              label: const Text('Filter by Date',
                                  style: TextStyle(fontSize: 12)),
                              style: TextButton.styleFrom(
                                visualDensity: VisualDensity.compact,
                                foregroundColor: AppTheme.primaryGreen,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),

                  // Payment Items List or Empty State
                  if (filtered.isEmpty)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: Center(
                        child: Padding(
                          padding: const EdgeInsets.all(32.0),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                width: 72,
                                height: 72,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: AppTheme.primaryGreen
                                      .withValues(alpha: 0.1),
                                ),
                                child: const Icon(
                                  Icons.receipt_long_rounded,
                                  color: AppTheme.primaryGreen,
                                  size: 36,
                                ),
                              ),
                              const SizedBox(height: 16),
                              Text(
                                _searchQuery.isNotEmpty
                                    ? 'No results found'
                                    : _isDateFilterActive
                                        ? 'No transactions on $_formattedSelectedDate'
                                        : 'No transactions yet',
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                _searchQuery.isNotEmpty
                                    ? 'No results matching "$_searchQuery"'
                                    : _isDateFilterActive
                                        ? 'No payments were recorded for this date. You can record a payment or view all dates.'
                                        : 'Record payments manually or allow SMS tracking to capture them automatically.',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: Colors.grey,
                                ),
                              ),
                              if (_isDateFilterActive) ...[
                                const SizedBox(height: 20),
                                OutlinedButton.icon(
                                  onPressed: () => setState(() {
                                    _isDateFilterActive = false;
                                    _recalculateFiltered();
                                  }),
                                  icon: const Icon(
                                      Icons.calendar_month_rounded,
                                      size: 16),
                                  label: const Text('View All Dates'),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    )
                  else
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 80),
                      sliver: SliverList(
                        delegate: SliverChildBuilderDelegate(
                          (context, index) {
                            final payment = filtered[index];
                            return PaymentTile(
                              payment: payment,
                              onTap: () => _showDetail(payment),
                              onDelete: () => _onDeletePayment(payment.id),
                            );
                          },
                          childCount: filtered.length,
                        ),
                      ),
                    ),
                ],
              ),
            ),
    );
  }
}

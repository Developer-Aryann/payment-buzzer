import 'package:flutter/material.dart';
import 'package:payment_tracker_app/theme/app_theme.dart';

class PaginationBar extends StatelessWidget {
  final int currentPage;
  final int totalPages;
  final int totalItems;
  final int pageSize;
  final Function(int page) onPageChanged;
  final Function(int size) onPageSizeChanged;

  const PaginationBar({
    super.key,
    required this.currentPage,
    required this.totalPages,
    required this.totalItems,
    required this.pageSize,
    required this.onPageChanged,
    required this.onPageSizeChanged,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final int startItem = totalItems == 0 ? 0 : (currentPage - 1) * pageSize + 1;
    final int endItem = (currentPage * pageSize) > totalItems
        ? totalItems
        : (currentPage * pageSize);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF131C2E) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0),
        ),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Count status
              Text(
                totalItems == 0
                    ? 'No payments found'
                    : 'Showing $startItem-$endItem of $totalItems',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey,
                ),
              ),

              // Page size selector
              Row(
                children: [
                  const Text(
                    'Per page: ',
                    style: TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                  DropdownButton<int>(
                    value: pageSize,
                    underline: const SizedBox(),
                    isDense: true,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: isDark ? Colors.white : Colors.black87,
                    ),
                    items: const [
                      DropdownMenuItem(value: 5, child: Text('5')),
                      DropdownMenuItem(value: 10, child: Text('10')),
                      DropdownMenuItem(value: 20, child: Text('20')),
                      DropdownMenuItem(value: 50, child: Text('50')),
                    ],
                    onChanged: (val) {
                      if (val != null && val != pageSize) {
                        onPageSizeChanged(val);
                      }
                    },
                  ),
                ],
              ),
            ],
          ),
          if (totalPages > 1) ...[
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // First page button
                IconButton(
                  onPressed: currentPage > 1 ? () => onPageChanged(1) : null,
                  icon: const Icon(Icons.first_page_rounded, size: 20),
                  visualDensity: VisualDensity.compact,
                  tooltip: 'First page',
                ),

                // Previous page button
                IconButton(
                  onPressed:
                      currentPage > 1 ? () => onPageChanged(currentPage - 1) : null,
                  icon: const Icon(Icons.chevron_left_rounded, size: 22),
                  visualDensity: VisualDensity.compact,
                  tooltip: 'Previous page',
                ),

                // Current Page / Total indicator
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryGreen.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    'Page $currentPage of $totalPages',
                    style: const TextStyle(
                      color: AppTheme.primaryGreen,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),

                // Next page button
                IconButton(
                  onPressed: currentPage < totalPages
                      ? () => onPageChanged(currentPage + 1)
                      : null,
                  icon: const Icon(Icons.chevron_right_rounded, size: 22),
                  visualDensity: VisualDensity.compact,
                  tooltip: 'Next page',
                ),

                // Last page button
                IconButton(
                  onPressed: currentPage < totalPages
                      ? () => onPageChanged(totalPages)
                      : null,
                  icon: const Icon(Icons.last_page_rounded, size: 20),
                  visualDensity: VisualDensity.compact,
                  tooltip: 'Last page',
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../models/offline_bill.dart';
import '../providers/offline_billing_provider.dart';

class OfflineQueueDialog extends ConsumerWidget {
  const OfflineQueueDialog({super.key});

  static void show(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => const OfflineQueueDialog(),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final offlineState = ref.watch(offlineBillingProvider);
    final df = DateFormat('yyyy-MM-dd HH:mm:ss');

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isShort = constraints.maxHeight < 500;

          return Container(
            constraints: const BoxConstraints(maxWidth: 580, maxHeight: 560),
            padding: EdgeInsets.all(isShort ? 12 : 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Icon(Icons.cloud_off, color: Colors.orange, size: 20),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'Offline Bill Queue',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    IconButton(
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                      icon: const Icon(Icons.close, size: 20),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
                if (!isShort) ...[
                  const SizedBox(height: 2),
                  Text(
                    'Bills saved locally during network disruptions are auto-synchronized with guaranteed idempotency.',
                    style: TextStyle(color: Colors.grey[600], fontSize: 11),
                  ),
                ],
                Divider(height: isShort ? 12 : 18),

                // Queue Statistics Pills (Responsive Wrap)
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    Wrap(
                      spacing: 4,
                      runSpacing: 4,
                      children: [
                        _buildStatBadge('Pending', offlineState.pendingCount, Colors.orange),
                        _buildStatBadge('Failed', offlineState.failedCount, Colors.red),
                        _buildStatBadge('Synced', offlineState.syncedCount, Colors.green),
                      ],
                    ),
                    if (offlineState.syncedCount > 0)
                      TextButton.icon(
                        style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2)),
                        icon: const Icon(Icons.cleaning_services, size: 12),
                        label: const Text('Clear Synced', style: TextStyle(fontSize: 10)),
                        onPressed: () {
                          ref.read(offlineBillingProvider.notifier).clearSyncedBills();
                        },
                      ),
                  ],
                ),
                SizedBox(height: isShort ? 6 : 10),

                if (offlineState.syncMessage != null)
                  Container(
                    padding: const EdgeInsets.all(6),
                    margin: const EdgeInsets.only(bottom: 6),
                    decoration: BoxDecoration(
                      color: Colors.indigo.shade50,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      offlineState.syncMessage!,
                      style: TextStyle(fontSize: 10, color: Colors.indigo.shade900),
                    ),
                  ),

                // Queue List
                Expanded(
                  child: offlineState.bills.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.check_circle_outline, size: isShort ? 28 : 44, color: Colors.green.shade400),
                              const SizedBox(height: 4),
                              const Text('No Pending Offline Bills', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                              if (!isShort) ...[
                                const SizedBox(height: 2),
                                Text(
                                  'All counter bills are synced with the backend.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(color: Colors.grey[600], fontSize: 11),
                                ),
                              ],
                            ],
                          ),
                        )
                      : ListView.separated(
                          itemCount: offlineState.bills.length,
                          separatorBuilder: (_, index) => const Divider(height: 1),
                          itemBuilder: (ctx, idx) {
                            final bill = offlineState.bills[idx];
                            return Padding(
                              padding: const EdgeInsets.symmetric(vertical: 6),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Padding(
                                    padding: const EdgeInsets.only(top: 2),
                                    child: _buildStatusIcon(bill.status),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Wrap(
                                          crossAxisAlignment: WrapCrossAlignment.center,
                                          spacing: 6,
                                          runSpacing: 4,
                                          children: [
                                            Text(bill.localId, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                                            _buildStatusBadge(bill.status),
                                            if (bill.serverBillNumber != null)
                                              Text(
                                                '→ ${bill.serverBillNumber}',
                                                style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.indigo, fontSize: 11),
                                              ),
                                          ],
                                        ),
                                        const SizedBox(height: 3),
                                        Text(
                                          '${df.format(bill.createdAt)} • ${bill.items.length} items • ₹${bill.finalTotal.toStringAsFixed(2)}',
                                          style: TextStyle(fontSize: 11, color: Colors.grey[700]),
                                        ),
                                        if (bill.errorMessage != null)
                                          Padding(
                                            padding: const EdgeInsets.only(top: 2),
                                            child: Text(
                                              'Error (retry #${bill.retryCount}): ${bill.errorMessage}',
                                              style: const TextStyle(color: Colors.red, fontSize: 10),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                ),

                SizedBox(height: isShort ? 6 : 10),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.indigo,
                    foregroundColor: Colors.white,
                    padding: EdgeInsets.symmetric(vertical: isShort ? 8 : 12),
                  ),
                  onPressed: offlineState.isSyncing
                      ? null
                      : () => ref.read(offlineBillingProvider.notifier).syncAllPendingBills(),
                  icon: offlineState.isSyncing
                      ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Icon(Icons.sync, size: 16),
                  label: Text(
                    offlineState.isSyncing ? 'Synchronizing...' : 'Sync Pending Bills Now',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: isShort ? 12 : 13),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildStatusIcon(OfflineBillStatus status) {
    switch (status) {
      case OfflineBillStatus.synced:
        return const Icon(Icons.check_circle, color: Colors.green, size: 18);
      case OfflineBillStatus.failed:
        return const Icon(Icons.error, color: Colors.red, size: 18);
      case OfflineBillStatus.syncing:
        return const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2));
      case OfflineBillStatus.pending:
        return const Icon(Icons.access_time, color: Colors.orange, size: 18);
    }
  }

  Widget _buildStatusBadge(OfflineBillStatus status) {
    Color bg = Colors.orange.shade100;
    Color fg = Colors.orange.shade900;
    String label = 'PENDING';

    if (status == OfflineBillStatus.synced) {
      bg = Colors.green.shade100;
      fg = Colors.green.shade900;
      label = 'SYNCED';
    } else if (status == OfflineBillStatus.failed) {
      bg = Colors.red.shade100;
      fg = Colors.red.shade900;
      label = 'FAILED';
    } else if (status == OfflineBillStatus.syncing) {
      bg = Colors.blue.shade100;
      fg = Colors.blue.shade900;
      label = 'SYNCING';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(4)),
      child: Text(label, style: TextStyle(color: fg, fontSize: 9, fontWeight: FontWeight.bold)),
    );
  }

  Widget _buildStatBadge(String label, int count, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Text(
        '$label: $count',
        style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: color),
      ),
    );
  }
}

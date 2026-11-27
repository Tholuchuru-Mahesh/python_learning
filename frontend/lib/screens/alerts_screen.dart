import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../providers/alerts_provider.dart';
import '../providers/auth_provider.dart';

class AlertsScreen extends ConsumerWidget {
  const AlertsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final alertsState = ref.watch(alertsProvider);
    final user = ref.watch(authProvider).user;
    final canAcknowledge = user?.hasPermission('UPDATE_STOCK') ?? false;
    final df = DateFormat('yyyy-MM-dd HH:mm');

    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'Low-Stock Alerts (${alertsState.alertCount} Active)',
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              IconButton(
                icon: const Icon(Icons.refresh),
                tooltip: 'Refresh Alerts',
                onPressed: () => ref.read(alertsProvider.notifier).fetchAlerts(),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'PRD §5.6: A single active alert is maintained per product when available stock reaches or falls below the configured threshold.',
            style: TextStyle(color: Colors.grey[600], fontSize: 11),
          ),
          const SizedBox(height: 12),

          Expanded(
            child: alertsState.isLoading
                ? const Center(child: CircularProgressIndicator())
                : alertsState.activeAlerts.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.check_circle_outline, size: 52, color: Colors.green.shade400),
                            const SizedBox(height: 12),
                            const Text('Stock Healthy', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                            const SizedBox(height: 4),
                            Text('All products are above their minimum stock thresholds.', style: TextStyle(color: Colors.grey[600], fontSize: 12)),
                          ],
                        ),
                      )
                    : ListView.separated(
                        itemCount: alertsState.activeAlerts.length,
                        separatorBuilder: (_, index) => const SizedBox(height: 8),
                        itemBuilder: (ctx, idx) {
                          final a = alertsState.activeAlerts[idx];
                          final isZero = a.currentStock <= 0;

                          return Card(
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                              side: BorderSide(color: isZero ? Colors.red.shade300 : Colors.amber.shade300),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: LayoutBuilder(
                                builder: (context, cardConstraints) {
                                  final isMobileAlert = cardConstraints.maxWidth < 480;

                                  return Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          CircleAvatar(
                                            radius: 18,
                                            backgroundColor: isZero ? Colors.red.shade100 : Colors.amber.shade100,
                                            child: Icon(
                                              isZero ? Icons.error_outline : Icons.warning_amber_rounded,
                                              color: isZero ? Colors.red.shade900 : Colors.amber.shade900,
                                              size: 18,
                                            ),
                                          ),
                                          const SizedBox(width: 10),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Text(a.productName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                                                const SizedBox(height: 2),
                                                Text(
                                                  'Category: ${a.category} • Triggered: ${df.format(a.triggeredAt)}',
                                                  style: TextStyle(fontSize: 11, color: Colors.grey[600]),
                                                ),
                                                const SizedBox(height: 3),
                                                Text(
                                                  'Current Stock: ${a.currentStock.toStringAsFixed(a.currentStock % 1 == 0 ? 0 : 2)} ${a.unit} (Min: ${a.threshold} ${a.unit})',
                                                  style: TextStyle(
                                                    fontWeight: FontWeight.bold,
                                                    fontSize: 12,
                                                    color: isZero ? Colors.red.shade700 : Colors.amber.shade900,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          if (!isMobileAlert && canAcknowledge) ...[
                                            const SizedBox(width: 8),
                                            OutlinedButton(
                                              style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6)),
                                              onPressed: () async {
                                                await ref.read(alertsProvider.notifier).acknowledgeAlert(a.id);
                                                if (context.mounted) {
                                                  ScaffoldMessenger.of(context).showSnackBar(
                                                    SnackBar(content: Text('Alert acknowledged for ${a.productName}')),
                                                  );
                                                }
                                              },
                                              child: const Text('Acknowledge', style: TextStyle(fontSize: 12)),
                                            ),
                                          ],
                                        ],
                                      ),
                                      if (isMobileAlert && canAcknowledge) ...[
                                        const SizedBox(height: 8),
                                        Align(
                                          alignment: Alignment.centerRight,
                                          child: OutlinedButton(
                                            style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6)),
                                            onPressed: () async {
                                              await ref.read(alertsProvider.notifier).acknowledgeAlert(a.id);
                                              if (context.mounted) {
                                                ScaffoldMessenger.of(context).showSnackBar(
                                                  SnackBar(content: Text('Alert acknowledged for ${a.productName}')),
                                                );
                                              }
                                            },
                                            child: const Text('Acknowledge', style: TextStyle(fontSize: 12)),
                                          ),
                                        ),
                                      ],
                                    ],
                                  );
                                },
                              ),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}

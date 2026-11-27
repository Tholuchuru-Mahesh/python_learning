import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/product.dart';
import '../providers/cart_provider.dart';
import '../providers/products_provider.dart';
import '../providers/billing_provider.dart';
import '../providers/offline_billing_provider.dart';
import '../providers/auth_provider.dart';
import '../widgets/receipt_dialog.dart';
import '../widgets/offline_queue_dialog.dart';

class BillingScreen extends ConsumerStatefulWidget {
  const BillingScreen({super.key});

  @override
  ConsumerState<BillingScreen> createState() => _BillingScreenState();
}

class _BillingScreenState extends ConsumerState<BillingScreen> {
  final _searchController = TextEditingController();
  final _discountController = TextEditingController();
  final _notesController = TextEditingController();
  bool _showHistory = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final shop = ref.read(authProvider).shop;
      if (shop != null) {
        ref.read(cartProvider.notifier).setTaxPercentage(shop.taxPercentage);
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _discountController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _completeBill() async {
    final cart = ref.read(cartProvider);
    if (cart.items.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Cart is empty. Add products to create a bill.')),
      );
      return;
    }

    final bill = await ref.read(billingProvider.notifier).createBill(
          items: cart.items,
          discountAmount: cart.discountAmount,
          notes: _notesController.text.trim().isNotEmpty ? _notesController.text.trim() : null,
        );

    if (bill != null) {
      // Clear cart
      ref.read(cartProvider.notifier).clear();
      _discountController.clear();
      _notesController.clear();
      // Refresh products to reflect new stock quantities
      ref.read(productsProvider.notifier).fetchProducts();

      // Show receipt modal immediately
      if (mounted) {
        ReceiptDialog.show(context, bill);
      }
    } else {
      final error = ref.read(billingProvider).errorMessage ?? 'Network unreachable';
      // Fallback to Offline Persistent Queue (PRD Release 1)
      final offlineBill = await ref.read(offlineBillingProvider.notifier).enqueueOfflineBill(
            cartItems: cart.items,
            subtotal: cart.subtotal,
            discountAmount: cart.discountAmount,
            taxAmount: cart.taxAmount,
            finalTotal: cart.finalTotal,
            notes: _notesController.text.trim().isNotEmpty ? _notesController.text.trim() : null,
          );

      ref.read(cartProvider.notifier).clear();
      _discountController.clear();
      _notesController.clear();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Network error ($error). Bill saved locally to Offline Queue (${offlineBill.localId}). Will auto-sync when online.',
            ),
            backgroundColor: Colors.orange.shade800,
            duration: const Duration(seconds: 5),
            action: SnackBarAction(
              label: 'View Queue',
              textColor: Colors.white,
              onPressed: () => OfflineQueueDialog.show(context),
            ),
          ),
        );
      }
    }
  }

  void _openMobileCartSheet(CartState cart, BillingState billingState, String currency) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.85,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        builder: (_, scrollController) => Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
          ),
          child: Column(
            children: [
              Container(
                margin: const EdgeInsets.symmetric(vertical: 8),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Expanded(
                child: Consumer(
                  builder: (context, ref, _) {
                    final liveCart = ref.watch(cartProvider);
                    final liveBilling = ref.watch(billingProvider);
                    return _buildCartPanel(liveCart, liveBilling, currency, isBottomSheet: true);
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cart = ref.watch(cartProvider);
    final productsState = ref.watch(productsProvider);
    final billingState = ref.watch(billingProvider);
    final shop = ref.watch(authProvider).shop;
    final currency = shop?.currency ?? '₹';

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 850;

        if (_showHistory) {
          return _buildBillHistoryView(billingState, currency);
        }

        return isWide
            ? Row(
                children: [
                  // Left: Products Grid
                  Expanded(
                    flex: 6,
                    child: _buildProductsPanel(productsState, currency, isWide: true),
                  ),
                  const VerticalDivider(width: 1),
                  // Right: Cart Panel
                  Expanded(
                    flex: 4,
                    child: _buildCartPanel(cart, billingState, currency),
                  ),
                ],
              )
            : Column(
                children: [
                  Expanded(
                    child: _buildProductsPanel(productsState, currency, isWide: false),
                  ),
                  // Sticky Bottom Mobile Cart Bar
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.08),
                          blurRadius: 8,
                          offset: const Offset(0, -2),
                        ),
                      ],
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    child: SafeArea(
                      top: false,
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  '${cart.itemCount} ${cart.itemCount == 1 ? "item" : "items"}',
                                  style: TextStyle(fontSize: 11, color: Colors.grey[700]),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                Text(
                                  '$currency${cart.finalTotal.toStringAsFixed(2)}',
                                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.indigo),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                          OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                            ),
                            icon: const Icon(Icons.shopping_cart_outlined, size: 16),
                            label: const Text('Cart', style: TextStyle(fontSize: 12)),
                            onPressed: () => _openMobileCartSheet(cart, billingState, currency),
                          ),
                          const SizedBox(width: 6),
                          ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.indigo,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                            ),
                            icon: billingState.isLoading
                                ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                                : const Icon(Icons.check, size: 16),
                            label: const Text('Bill', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                            onPressed: cart.items.isEmpty || billingState.isLoading ? null : _completeBill,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              );
      },
    );
  }

  Widget _buildProductsPanel(ProductsState productsState, String currency, {required bool isWide}) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final panelWidth = constraints.maxWidth;
        final isCompact = panelWidth < 680;

        return Column(
          children: [
            // Top Toolbar
            Padding(
              padding: const EdgeInsets.all(12),
              child: isCompact
                  ? Column(
                      children: [
                        TextField(
                          controller: _searchController,
                          decoration: InputDecoration(
                            hintText: 'Search products by name...',
                            prefixIcon: const Icon(Icons.search),
                            suffixIcon: _searchController.text.isNotEmpty
                                ? IconButton(
                                    icon: const Icon(Icons.clear),
                                    onPressed: () {
                                      _searchController.clear();
                                      ref.read(productsProvider.notifier).setSearchQuery('');
                                    },
                                  )
                                : null,
                            isDense: true,
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                          ),
                          onChanged: (val) {
                            ref.read(productsProvider.notifier).setSearchQuery(val);
                          },
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: Consumer(
                                builder: (context, ref, _) {
                                  final offState = ref.watch(offlineBillingProvider);
                                  return Badge(
                                    isLabelVisible: offState.totalUnsynced > 0,
                                    label: Text('${offState.totalUnsynced}'),
                                    backgroundColor: Colors.orange,
                                    child: OutlinedButton.icon(
                                      style: OutlinedButton.styleFrom(
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                                      ),
                                      icon: Icon(
                                        Icons.cloud_sync_outlined,
                                        size: 16,
                                        color: offState.totalUnsynced > 0 ? Colors.orange.shade800 : null,
                                      ),
                                      label: const Text('Offline Queue', style: TextStyle(fontSize: 12)),
                                      onPressed: () => OfflineQueueDialog.show(context),
                                    ),
                                  );
                                },
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                                ),
                                icon: const Icon(Icons.history, size: 16),
                                label: const Text('Reprint Bills', style: TextStyle(fontSize: 12)),
                                onPressed: () {
                                  ref.read(billingProvider.notifier).fetchBills();
                                  setState(() => _showHistory = true);
                                },
                              ),
                            ),
                          ],
                        ),
                      ],
                    )
                  : Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _searchController,
                            decoration: InputDecoration(
                              hintText: 'Search products by name...',
                              prefixIcon: const Icon(Icons.search),
                              suffixIcon: _searchController.text.isNotEmpty
                                  ? IconButton(
                                      icon: const Icon(Icons.clear),
                                      onPressed: () {
                                        _searchController.clear();
                                        ref.read(productsProvider.notifier).setSearchQuery('');
                                      },
                                    )
                                  : null,
                              isDense: true,
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                            ),
                            onChanged: (val) {
                              ref.read(productsProvider.notifier).setSearchQuery(val);
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        Consumer(
                          builder: (context, ref, _) {
                            final offState = ref.watch(offlineBillingProvider);
                            return Badge(
                              isLabelVisible: offState.totalUnsynced > 0,
                              label: Text('${offState.totalUnsynced}'),
                              backgroundColor: Colors.orange,
                              child: OutlinedButton.icon(
                                icon: Icon(
                                  Icons.cloud_sync_outlined,
                                  size: 18,
                                  color: offState.totalUnsynced > 0 ? Colors.orange.shade800 : null,
                                ),
                                label: const Text('Offline Queue'),
                                onPressed: () => OfflineQueueDialog.show(context),
                              ),
                            );
                          },
                        ),
                        const SizedBox(width: 8),
                        OutlinedButton.icon(
                          icon: const Icon(Icons.history, size: 18),
                          label: const Text('Bills / Reprint'),
                          onPressed: () {
                            ref.read(billingProvider.notifier).fetchBills();
                            setState(() => _showHistory = true);
                          },
                        ),
                      ],
                    ),
            ),

            // Category Filter Chips
            SizedBox(
              height: 38,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                children: productsState.categories.map((cat) {
                  final isSelected = (productsState.selectedCategory ?? 'All') == cat;
                  return Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      label: Text(cat, style: TextStyle(fontSize: 12, color: isSelected ? Colors.white : Colors.black87)),
                      selected: isSelected,
                      selectedColor: Colors.indigo,
                      onSelected: (selected) {
                        if (selected) {
                          ref.read(productsProvider.notifier).setCategory(cat == 'All' ? null : cat);
                        }
                      },
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 8),

            // Products Grid
            Expanded(
              child: productsState.isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : productsState.filteredProducts.isEmpty
                      ? Center(
                          child: Text(
                            'No products found matching your search.',
                            style: TextStyle(color: Colors.grey[600]),
                          ),
                        )
                      : GridView.builder(
                          padding: const EdgeInsets.all(12),
                          gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                            maxCrossAxisExtent: panelWidth < 360 ? 160 : 210,
                            childAspectRatio: panelWidth < 360 ? 0.95 : 1.15,
                            crossAxisSpacing: 10,
                            mainAxisSpacing: 10,
                          ),
                          itemCount: productsState.filteredProducts.length,
                          itemBuilder: (ctx, idx) {
                            final product = productsState.filteredProducts[idx];
                            return _buildProductCard(product, currency);
                          },
                        ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildProductCard(Product product, String currency) {
    final isOutOfStock = product.currentStock <= 0;

    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(
          color: product.isLowStock ? Colors.orange.shade300 : Colors.grey.shade300,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: isOutOfStock
            ? () {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('${product.name} is currently out of stock')),
                );
              }
            : () {
                ref.read(cartProvider.notifier).addToCart(product);
              },
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.indigo.shade50,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        product.category,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 10, color: Colors.indigo.shade700, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                    decoration: BoxDecoration(
                      color: isOutOfStock
                          ? Colors.red.shade100
                          : (product.isLowStock ? Colors.amber.shade100 : Colors.green.shade100),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      isOutOfStock
                          ? 'Out'
                          : '${product.currentStock.toStringAsFixed(product.currentStock % 1 == 0 ? 0 : 2)} ${product.unit}',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: isOutOfStock
                            ? Colors.red.shade900
                            : (product.isLowStock ? Colors.amber.shade900 : Colors.green.shade900),
                      ),
                    ),
                  ),
                ],
              ),
              const Spacer(),
              Text(
                product.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12),
              ),
              const SizedBox(height: 4),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: Text(
                      '$currency${product.sellingPrice.toStringAsFixed(2)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.indigo),
                    ),
                  ),
                  const Icon(Icons.add_shopping_cart, size: 16, color: Colors.indigo),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCartPanel(CartState cart, BillingState billingState, String currency, {bool isBottomSheet = false}) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final panelWidth = constraints.maxWidth;
        final isNarrow = panelWidth < 450;

        return Container(
          color: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      'Current Bill (${cart.itemCount} items)',
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (cart.items.isNotEmpty)
                    TextButton.icon(
                      style: TextButton.styleFrom(padding: EdgeInsets.zero),
                      icon: const Icon(Icons.delete_outline, size: 16, color: Colors.red),
                      label: const Text('Clear', style: TextStyle(color: Colors.red, fontSize: 12)),
                      onPressed: () {
                        ref.read(cartProvider.notifier).clear();
                      },
                    ),
                ],
              ),
              const Divider(height: 16),

              // Cart Items List
              Expanded(
                child: cart.items.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.shopping_basket_outlined, size: 40, color: Colors.grey[400]),
                            const SizedBox(height: 8),
                            Text('Your cart is empty', style: TextStyle(color: Colors.grey[600])),
                            const SizedBox(height: 4),
                            Text('Tap products to add them to this bill', style: TextStyle(color: Colors.grey[400], fontSize: 11)),
                          ],
                        ),
                      )
                    : ListView.separated(
                        itemCount: cart.items.length,
                        separatorBuilder: (_, index) => const Divider(height: 10),
                        itemBuilder: (ctx, idx) {
                          final item = cart.items[idx];
                          return isNarrow
                              ? Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            item.product.name,
                                            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                        IconButton(
                                          padding: EdgeInsets.zero,
                                          constraints: const BoxConstraints(),
                                          icon: const Icon(Icons.close, size: 16, color: Colors.grey),
                                          onPressed: () => ref.read(cartProvider.notifier).removeFromCart(item.product.id),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 2),
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          '$currency${item.unitPrice.toStringAsFixed(2)} / ${item.product.unit}',
                                          style: TextStyle(color: Colors.grey[600], fontSize: 11),
                                        ),
                                        Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            IconButton(
                                              padding: EdgeInsets.zero,
                                              constraints: const BoxConstraints(),
                                              icon: const Icon(Icons.remove_circle_outline, size: 18),
                                              onPressed: () {
                                                ref.read(cartProvider.notifier).updateQuantity(item.product.id, item.quantity - 1);
                                              },
                                            ),
                                            Padding(
                                              padding: const EdgeInsets.symmetric(horizontal: 6),
                                              child: Text(
                                                item.quantity.toStringAsFixed(item.quantity % 1 == 0 ? 0 : 2),
                                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                                              ),
                                            ),
                                            IconButton(
                                              padding: EdgeInsets.zero,
                                              constraints: const BoxConstraints(),
                                              icon: const Icon(Icons.add_circle_outline, size: 18),
                                              onPressed: () {
                                                ref.read(cartProvider.notifier).updateQuantity(item.product.id, item.quantity + 1);
                                              },
                                            ),
                                            const SizedBox(width: 8),
                                            Text(
                                              '$currency${item.lineTotal.toStringAsFixed(2)}',
                                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ],
                                )
                              : Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            item.product.name,
                                            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                          Text(
                                            '$currency${item.unitPrice.toStringAsFixed(2)} / ${item.product.unit}',
                                            style: TextStyle(color: Colors.grey[600], fontSize: 11),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        IconButton(
                                          icon: const Icon(Icons.remove_circle_outline, size: 18),
                                          onPressed: () {
                                            ref.read(cartProvider.notifier).updateQuantity(item.product.id, item.quantity - 1);
                                          },
                                        ),
                                        Text(
                                          item.quantity.toStringAsFixed(item.quantity % 1 == 0 ? 0 : 2),
                                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                                        ),
                                        IconButton(
                                          icon: const Icon(Icons.add_circle_outline, size: 18),
                                          onPressed: () {
                                            ref.read(cartProvider.notifier).updateQuantity(item.product.id, item.quantity + 1);
                                          },
                                        ),
                                      ],
                                    ),
                                    SizedBox(
                                      width: 60,
                                      child: Text(
                                        '$currency${item.lineTotal.toStringAsFixed(2)}',
                                        textAlign: TextAlign.right,
                                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                                      ),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.close, size: 16, color: Colors.grey),
                                      onPressed: () {
                                        ref.read(cartProvider.notifier).removeFromCart(item.product.id);
                                      },
                                    ),
                                  ],
                                );
                        },
                      ),
              ),

              const Divider(height: 12),

              // Discount & Notes
              if (isNarrow) ...[
                TextField(
                  controller: _discountController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    labelText: 'Discount ($currency)',
                    isDense: true,
                    border: const OutlineInputBorder(),
                  ),
                  onChanged: (val) {
                    final d = double.tryParse(val) ?? 0.0;
                    ref.read(cartProvider.notifier).setDiscount(d);
                  },
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _notesController,
                  decoration: const InputDecoration(
                    labelText: 'Bill Notes (optional)',
                    isDense: true,
                    border: OutlineInputBorder(),
                  ),
                ),
              ] else
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _discountController,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: InputDecoration(
                          labelText: 'Discount ($currency)',
                          isDense: true,
                          border: const OutlineInputBorder(),
                        ),
                        onChanged: (val) {
                          final d = double.tryParse(val) ?? 0.0;
                          ref.read(cartProvider.notifier).setDiscount(d);
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _notesController,
                        decoration: const InputDecoration(
                          labelText: 'Bill Notes (optional)',
                          isDense: true,
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                  ],
                ),
              const SizedBox(height: 10),

              // Financial Breakdown
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Subtotal', style: TextStyle(fontSize: 12)),
                  Flexible(
                    child: Text(
                      '$currency${cart.subtotal.toStringAsFixed(2)}',
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              if (cart.discountAmount > 0)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Discount', style: TextStyle(fontSize: 12, color: Colors.green)),
                      Flexible(
                        child: Text(
                          '-$currency${cart.discountAmount.toStringAsFixed(2)}',
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.green),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              if (cart.taxAmount > 0)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Tax (${cart.taxPercentage}%)', style: const TextStyle(fontSize: 12)),
                      Flexible(
                        child: Text(
                          '+$currency${cart.taxAmount.toStringAsFixed(2)}',
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 4),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Final Total', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                  Flexible(
                    child: Text(
                      '$currency${cart.finalTotal.toStringAsFixed(2)}',
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.indigo),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Action Button
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
                  backgroundColor: Colors.indigo,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                onPressed: cart.items.isEmpty || billingState.isLoading
                    ? null
                    : () {
                        if (isBottomSheet) Navigator.of(context).pop();
                        _completeBill();
                      },
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (billingState.isLoading)
                      const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    else
                      const Icon(Icons.check_circle_outline, size: 18),
                    const SizedBox(width: 8),
                    const Flexible(
                      child: Text(
                        'Complete & Print Bill',
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildBillHistoryView(BillingState billingState, String currency) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          color: Colors.white,
          child: Row(
            children: [
              IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: () => setState(() => _showHistory = false),
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Completed Bills & History',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              IconButton(
                icon: const Icon(Icons.refresh),
                onPressed: () => ref.read(billingProvider.notifier).fetchBills(),
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: billingState.isLoading
              ? const Center(child: CircularProgressIndicator())
              : billingState.bills.isEmpty
                  ? Center(child: Text('No bills recorded yet.', style: TextStyle(color: Colors.grey[600])))
                  : ListView.separated(
                      padding: const EdgeInsets.all(12),
                      itemCount: billingState.bills.length,
                      separatorBuilder: (_, index) => const SizedBox(height: 8),
                      itemBuilder: (ctx, idx) {
                        final b = billingState.bills[idx];
                        return Card(
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: LayoutBuilder(
                              builder: (context, constraints) {
                                final isSmall = constraints.maxWidth < 450;
                                return Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        CircleAvatar(
                                          radius: 16,
                                          backgroundColor: Colors.indigo.shade50,
                                          child: const Icon(Icons.receipt, color: Colors.indigo, size: 18),
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Row(
                                                children: [
                                                  Text(b.billNumber, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                                                  if (b.reprintCount > 0) ...[
                                                    const SizedBox(width: 6),
                                                    Container(
                                                      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                                                      decoration: BoxDecoration(color: Colors.amber.shade100, borderRadius: BorderRadius.circular(4)),
                                                      child: Text('Reprinted x${b.reprintCount}', style: TextStyle(fontSize: 9, color: Colors.amber.shade900)),
                                                    ),
                                                  ],
                                                ],
                                              ),
                                              Text(
                                                'Cashier: ${b.staffName ?? "Staff"} • ${b.itemCount} items',
                                                style: TextStyle(color: Colors.grey[600], fontSize: 11),
                                              ),
                                            ],
                                          ),
                                        ),
                                        if (!isSmall) ...[
                                          Text(
                                            '$currency${b.finalTotal.toStringAsFixed(2)}',
                                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Colors.indigo),
                                          ),
                                          const SizedBox(width: 10),
                                          ElevatedButton.icon(
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor: Colors.grey.shade200,
                                              foregroundColor: Colors.black87,
                                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                            ),
                                            icon: const Icon(Icons.print, size: 14),
                                            label: const Text('Reprint', style: TextStyle(fontSize: 12)),
                                            onPressed: () async {
                                              final reprintBill = await ref.read(billingProvider.notifier).reprintBill(b.id);
                                              if (reprintBill != null && mounted) {
                                                ReceiptDialog.show(this.context, reprintBill);
                                              }
                                            },
                                          ),
                                        ],
                                      ],
                                    ),
                                    if (isSmall) ...[
                                      const Divider(height: 16),
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          Text(
                                            '$currency${b.finalTotal.toStringAsFixed(2)}',
                                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.indigo),
                                          ),
                                          ElevatedButton.icon(
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor: Colors.grey.shade200,
                                              foregroundColor: Colors.black87,
                                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                            ),
                                            icon: const Icon(Icons.print, size: 14),
                                            label: const Text('Reprint Receipt', style: TextStyle(fontSize: 12)),
                                            onPressed: () async {
                                              final reprintBill = await ref.read(billingProvider.notifier).reprintBill(b.id);
                                              if (reprintBill != null && mounted) {
                                                ReceiptDialog.show(this.context, reprintBill);
                                              }
                                            },
                                          ),
                                        ],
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
    );
  }
}

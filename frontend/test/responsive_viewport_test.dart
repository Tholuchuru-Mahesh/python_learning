import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frontend/models/user.dart';
import 'package:frontend/models/shop.dart';
import 'package:frontend/models/product.dart';
import 'package:frontend/models/bill.dart';
import 'package:frontend/providers/auth_provider.dart';
import 'package:frontend/providers/products_provider.dart';
import 'package:frontend/screens/login_screen.dart';
import 'package:frontend/screens/main_layout.dart';
import 'package:frontend/screens/billing_screen.dart';
import 'package:frontend/screens/products_screen.dart';
import 'package:frontend/screens/inventory_screen.dart';
import 'package:frontend/screens/reports_screen.dart';
import 'package:frontend/screens/staff_screen.dart';
import 'package:frontend/screens/settings_screen.dart';
import 'package:frontend/screens/alerts_screen.dart';
import 'package:frontend/widgets/receipt_dialog.dart';
import 'package:frontend/widgets/offline_queue_dialog.dart';

class MockAuthNotifier extends StateNotifier<AuthState> implements AuthNotifier {
  MockAuthNotifier(super.initial);

  @override
  Future<void> checkAuth() async {}

  @override
  Future<bool> login(String username, String password) async => true;

  @override
  Future<bool> registerShop({
    required String shopName,
    required String ownerFullName,
    required String username,
    required String password,
    String? currency,
    String? address,
    String? phone,
  }) async => true;

  @override
  Future<void> updateShop(Shop updatedShop) async {
    state = state.copyWith(shop: updatedShop);
  }

  @override
  Future<void> logout() async {
    state = AuthState(status: AuthStatus.unauthenticated);
  }
}

class MockProductsNotifier extends StateNotifier<ProductsState> implements ProductsNotifier {
  MockProductsNotifier(super.initial);

  @override
  Future<void> fetchProducts() async {}

  @override
  void setSearchQuery(String query) {
    state = state.copyWith(searchQuery: query);
  }

  @override
  void setCategory(String? category) {
    state = state.copyWith(selectedCategory: category);
  }

  @override
  Future<bool> createProduct({
    required String name,
    String? category,
    String? unit,
    required double purchaseCost,
    required double sellingPrice,
    double? openingStock,
    double? lowStockThreshold,
    String? description,
  }) async => true;

  @override
  Future<bool> updateProduct({
    required String id,
    String? name,
    String? category,
    String? unit,
    double? purchaseCost,
    double? sellingPrice,
    double? lowStockThreshold,
    String? description,
    bool? isActive,
  }) async => true;

  @override
  Future<bool> deactivateProduct(String id) async => true;
}

final testShop = Shop(
  id: 'shop-1',
  name: 'City Supermarket & Provisions',
  currency: '₹',
  taxPercentage: 5.0,
  receiptHeader: 'Quality Groceries at Honest Prices',
  receiptFooter: 'Thank you for shopping with us!',
);

final testOwnerUser = User(
  id: 'user-1',
  fullName: 'Ramesh Sharma',
  username: 'owner',
  isOwner: true,
  isActive: true,
  permissions: [
    'CREATE_BILLS',
    'VIEW_PRODUCTS',
    'ADD_EDIT_PRODUCTS',
    'UPDATE_STOCK',
    'VIEW_SALES_REPORTS',
    'VIEW_PROFIT_REPORTS',
    'MANAGE_STAFF',
    'SHOP_SETTINGS',
  ],
);

final testProduct = Product(
  id: 'prod-1',
  name: 'Organic Basmati Rice Extra Long Grain Premium Bag',
  category: 'Grains & Pulses',
  unit: 'kg',
  purchaseCost: 90.0,
  sellingPrice: 120.0,
  currentStock: 15.0,
  lowStockThreshold: 10.0,
  isActive: true,
);

final testBill = Bill(
  id: 'bill-1',
  billNumber: 'BILL-2026-0001',
  status: 'COMPLETED',
  subtotal: 240.0,
  discountAmount: 20.0,
  taxAmount: 11.0,
  finalTotal: 231.0,
  totalCostBasis: 180.0,
  estimatedGrossProfit: 51.0,
  items: [
    BillItemSnapshot(
      id: 'bi-1',
      productId: 'prod-1',
      productName: 'Organic Basmati Rice Extra Long Grain Premium Bag',
      quantity: 2.0,
      unit: 'kg',
      unitPrice: 120.0,
      unitCost: 90.0,
      lineTotal: 240.0,
      lineProfit: 60.0,
    ),
  ],
  createdAt: DateTime(2026, 1, 1, 14, 30),
  shopName: 'City Supermarket & Provisions',
  shopCurrency: '₹',
  staffName: 'Ramesh Sharma',
  reprintCount: 0,
);

const testViewports = [
  Size(320, 568),   // Small mobile
  Size(360, 800),   // Mobile
  Size(375, 812),   // Mobile (iPhone SE/Mini)
  Size(390, 844),   // Mobile (iPhone 12/13/14)
  Size(414, 896),   // Mobile (iPhone Plus/XR)
  Size(430, 932),   // Large mobile (Pro Max)
  Size(600, 960),   // Small tablet
  Size(768, 1024),  // Tablet (iPad)
  Size(1024, 1366), // Large tablet (iPad Pro)
  Size(1280, 720),  // Small laptop
  Size(1366, 768),  // Standard laptop
  Size(1440, 900),  // Desktop
  Size(1920, 1080), // Large desktop
  Size(844, 390),   // Mobile Landscape / WebView
  Size(640, 360),   // Android Landscape WebView / Embedded POS
  Size(390, 480),   // Mobile WebView with Soft-Keyboard
];

void main() {
  setUp(() {
    FlutterError.onError = (FlutterErrorDetails details) {
      FlutterError.dumpErrorToConsole(details);
    };
  });
  Widget buildTestWrapper({
    required Widget child,
    AuthState? authState,
    ProductsState? productsState,
  }) {
    return ProviderScope(
      overrides: [
        authProvider.overrideWith((ref) => MockAuthNotifier(
              authState ??
                  AuthState(
                    status: AuthStatus.authenticated,
                    user: testOwnerUser,
                    shop: testShop,
                  ),
            )),
        productsProvider.overrideWith((ref) => MockProductsNotifier(
              productsState ??
                  ProductsState(
                    products: [testProduct],
                  ),
            )),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
        ),
        home: child,
      ),
    );
  }

  group('Phase 3 & 8: Responsive Viewport Verification Across All Screen Sizes', () {
    for (final size in testViewports) {
      final sizeLabel = '${size.width.toInt()}x${size.height.toInt()}';

      testWidgets('1. LoginScreen renders without overflow on $sizeLabel', (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(
          buildTestWrapper(
            child: const LoginScreen(),
            authState: AuthState(status: AuthStatus.unauthenticated),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull, reason: 'LoginScreen overflowed on $sizeLabel');
        expect(find.text('Unified POS Platform'), findsOneWidget);
        expect(find.text('Sign In'), findsOneWidget);
      });

      testWidgets('2. MainLayout & App Navigation renders without overflow on $sizeLabel', (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(
          buildTestWrapper(
            child: const MainLayout(),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull, reason: 'MainLayout overflowed on $sizeLabel');
        expect(find.byType(AppBar), findsOneWidget);
      });

      testWidgets('3. BillingScreen renders without overflow on $sizeLabel', (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(
          buildTestWrapper(
            child: const Scaffold(body: BillingScreen()),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull, reason: 'BillingScreen overflowed on $sizeLabel');
      });

      testWidgets('4. ProductsScreen renders without overflow on $sizeLabel', (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(
          buildTestWrapper(
            child: const Scaffold(body: ProductsScreen()),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull, reason: 'ProductsScreen overflowed on $sizeLabel');
        expect(find.text(testProduct.name), findsOneWidget);
      });

      testWidgets('5. InventoryScreen renders without overflow on $sizeLabel', (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(
          buildTestWrapper(
            child: const Scaffold(body: InventoryScreen()),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull, reason: 'InventoryScreen overflowed on $sizeLabel');
      });

      testWidgets('6. ReportsScreen renders without overflow on $sizeLabel', (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(
          buildTestWrapper(
            child: const Scaffold(body: ReportsScreen()),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull, reason: 'ReportsScreen overflowed on $sizeLabel');
      });

      testWidgets('7. StaffScreen renders without overflow on $sizeLabel', (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(
          buildTestWrapper(
            child: const Scaffold(body: StaffScreen()),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull, reason: 'StaffScreen overflowed on $sizeLabel');
      });

      testWidgets('8. SettingsScreen renders without overflow on $sizeLabel', (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(
          buildTestWrapper(
            child: const Scaffold(body: SettingsScreen()),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull, reason: 'SettingsScreen overflowed on $sizeLabel');
      });

      testWidgets('9. AlertsScreen renders without overflow on $sizeLabel', (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(
          buildTestWrapper(
            child: const Scaffold(body: AlertsScreen()),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull, reason: 'AlertsScreen overflowed on $sizeLabel');
      });

      testWidgets('10. ReceiptDialog renders without overflow on $sizeLabel', (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(
          buildTestWrapper(
            child: Scaffold(
              body: Center(
                child: ReceiptDialog(bill: testBill),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull, reason: 'ReceiptDialog overflowed on $sizeLabel');
        expect(find.text('TOTAL'), findsOneWidget);
      });

      testWidgets('11. OfflineQueueDialog renders without overflow on $sizeLabel', (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(
          buildTestWrapper(
            child: const Scaffold(
              body: Center(
                child: OfflineQueueDialog(),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull, reason: 'OfflineQueueDialog overflowed on $sizeLabel');
        expect(find.text('Offline Bill Queue'), findsOneWidget);
      });
    }
  });
}

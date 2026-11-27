import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/user.dart';
import '../providers/auth_provider.dart';
import '../providers/alerts_provider.dart';
import 'billing_screen.dart';
import 'products_screen.dart';
import 'inventory_screen.dart';
import 'alerts_screen.dart';
import 'reports_screen.dart';
import 'staff_screen.dart';
import 'settings_screen.dart';

class NavTabItem {
  final String label;
  final IconData icon;
  final IconData activeIcon;
  final Widget widget;
  final String? requiredPermission;

  NavTabItem({
    required this.label,
    required this.icon,
    required this.activeIcon,
    required this.widget,
    this.requiredPermission,
  });
}

class MainLayout extends ConsumerStatefulWidget {
  const MainLayout({super.key});

  @override
  ConsumerState<MainLayout> createState() => _MainLayoutState();
}

class _MainLayoutState extends ConsumerState<MainLayout> {
  int _selectedIndex = 0;
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  List<NavTabItem> _getPermittedTabs(User? user) {
    final allTabs = [
      NavTabItem(
        label: 'POS Billing',
        icon: Icons.point_of_sale_outlined,
        activeIcon: Icons.point_of_sale,
        widget: const BillingScreen(),
        requiredPermission: 'CREATE_BILLS',
      ),
      NavTabItem(
        label: 'Catalogue',
        icon: Icons.storefront_outlined,
        activeIcon: Icons.storefront,
        widget: const ProductsScreen(),
        requiredPermission: 'VIEW_PRODUCTS',
      ),
      NavTabItem(
        label: 'Inventory',
        icon: Icons.inventory_2_outlined,
        activeIcon: Icons.inventory_2,
        widget: const InventoryScreen(),
        requiredPermission: 'VIEW_PRODUCTS',
      ),
      NavTabItem(
        label: 'Low-Stock',
        icon: Icons.notifications_none_outlined,
        activeIcon: Icons.notifications,
        widget: const AlertsScreen(),
        requiredPermission: 'VIEW_PRODUCTS',
      ),
      NavTabItem(
        label: 'Reports',
        icon: Icons.analytics_outlined,
        activeIcon: Icons.analytics,
        widget: const ReportsScreen(),
        requiredPermission: 'VIEW_SALES_REPORTS',
      ),
      NavTabItem(
        label: 'Staff',
        icon: Icons.group_outlined,
        activeIcon: Icons.group,
        widget: const StaffScreen(),
        requiredPermission: 'MANAGE_STAFF',
      ),
      NavTabItem(
        label: 'Settings',
        icon: Icons.settings_outlined,
        activeIcon: Icons.settings,
        widget: const SettingsScreen(),
        requiredPermission: 'SHOP_SETTINGS',
      ),
    ];

    if (user == null) return [];

    return allTabs.where((tab) {
      if (user.isOwner) return true;
      if (tab.requiredPermission == null) return true;
      return user.hasPermission(tab.requiredPermission!);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final alertsState = ref.watch(alertsProvider);
    final user = authState.user;
    final shop = authState.shop;

    final permittedTabs = _getPermittedTabs(user);

    if (permittedTabs.isEmpty) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text('No accessible modules granted to this staff account.'),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () => ref.read(authProvider.notifier).logout(),
                child: const Text('Sign Out'),
              ),
            ],
          ),
        ),
      );
    }

    if (_selectedIndex >= permittedTabs.length) {
      _selectedIndex = 0;
    }

    final currentTab = permittedTabs[_selectedIndex];

    return LayoutBuilder(
      builder: (context, constraints) {
        final isDesktop = constraints.maxWidth >= 768;
        final isSmallMobile = constraints.maxWidth < 400;

        return Scaffold(
          key: _scaffoldKey,
          appBar: AppBar(
            elevation: 1,
            backgroundColor: Colors.white,
            foregroundColor: Colors.black87,
            leading: !isDesktop
                ? IconButton(
                    icon: const Icon(Icons.menu),
                    tooltip: 'Navigation Menu',
                    onPressed: () {
                      _scaffoldKey.currentState?.openDrawer();
                    },
                  )
                : null,
            titleSpacing: isDesktop ? 16 : 4,
            title: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.store, color: Colors.indigo.shade700, size: 22),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    shop?.name ?? 'Unified POS',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: isSmallMobile ? 14 : 16,
                    ),
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                  ),
                ),
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.indigo.shade50,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    shop?.currency ?? '₹',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: Colors.indigo.shade800,
                    ),
                  ),
                ),
              ],
            ),
            actions: [
              // Low stock alert bell badge
              Stack(
                alignment: Alignment.center,
                children: [
                  IconButton(
                    icon: const Icon(Icons.notifications_outlined),
                    tooltip: 'Low-Stock Alerts',
                    onPressed: () {
                      final alertTabIndex = permittedTabs.indexWhere((t) => t.label == 'Low-Stock');
                      if (alertTabIndex >= 0) {
                        setState(() => _selectedIndex = alertTabIndex);
                      }
                    },
                  ),
                  if (alertsState.alertCount > 0)
                    Positioned(
                      top: 8,
                      right: 8,
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: const BoxDecoration(color: Colors.red, shape: BoxShape.circle),
                        constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
                        child: Text(
                          '${alertsState.alertCount}',
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(width: 4),

              // User Info Pill (compact on small mobile, expanded on desktop/tablet)
              if (!isSmallMobile)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  constraints: const BoxConstraints(maxWidth: 150),
                  decoration: BoxDecoration(
                    color: user?.isOwner ?? false ? Colors.amber.shade100 : Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: user?.isOwner ?? false ? Colors.amber.shade400 : Colors.grey.shade300),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        user?.isOwner ?? false ? Icons.admin_panel_settings : Icons.person,
                        size: 14,
                        color: user?.isOwner ?? false ? Colors.amber.shade900 : Colors.black87,
                      ),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          user?.fullName ?? 'User',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: user?.isOwner ?? false ? Colors.amber.shade900 : Colors.black87,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(width: 4),

              // Logout Button
              IconButton(
                icon: const Icon(Icons.logout, size: 20),
                tooltip: 'Sign Out',
                onPressed: () => ref.read(authProvider.notifier).logout(),
              ),
              const SizedBox(width: 4),
            ],
          ),
          drawer: !isDesktop
              ? Drawer(
                  child: Column(
                    children: [
                      UserAccountsDrawerHeader(
                        decoration: BoxDecoration(
                          color: Colors.indigo.shade700,
                        ),
                        currentAccountPicture: CircleAvatar(
                          backgroundColor: Colors.white,
                          child: Icon(
                            user?.isOwner ?? false ? Icons.admin_panel_settings : Icons.person,
                            color: Colors.indigo.shade800,
                            size: 32,
                          ),
                        ),
                        accountName: Text(
                          user?.fullName ?? 'User',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                        accountEmail: Row(
                          children: [
                            Text(user?.isOwner ?? false ? 'Role: Owner (Full Access)' : 'Staff: @${user?.username ?? ""}'),
                            const SizedBox(width: 6),
                            if (user?.isOwner ?? false)
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                                decoration: BoxDecoration(
                                  color: Colors.amber.shade400,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: const Text(
                                  'OWNER',
                                  style: TextStyle(color: Colors.black87, fontSize: 10, fontWeight: FontWeight.bold),
                                ),
                              ),
                          ],
                        ),
                      ),
                      ListTile(
                        leading: const Icon(Icons.store, color: Colors.indigo),
                        title: Text(shop?.name ?? 'Shop', style: const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Text('Currency: ${shop?.currency ?? "₹"} • Tax: ${shop?.taxPercentage ?? 0}%'),
                      ),
                      const Divider(),
                      Expanded(
                        child: ListView.builder(
                          padding: EdgeInsets.zero,
                          itemCount: permittedTabs.length,
                          itemBuilder: (ctx, idx) {
                            final tab = permittedTabs[idx];
                            final isSelected = idx == _selectedIndex;

                            return ListTile(
                              leading: Icon(
                                isSelected ? tab.activeIcon : tab.icon,
                                color: isSelected ? Colors.indigo : Colors.grey[700],
                              ),
                              title: Text(
                                tab.label,
                                style: TextStyle(
                                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                                  color: isSelected ? Colors.indigo : Colors.black87,
                                ),
                              ),
                              selected: isSelected,
                              selectedTileColor: Colors.indigo.shade50,
                              onTap: () {
                                setState(() => _selectedIndex = idx);
                                Navigator.of(context).pop();
                              },
                            );
                          },
                        ),
                      ),
                      const Divider(),
                      ListTile(
                        leading: const Icon(Icons.logout, color: Colors.red),
                        title: const Text('Sign Out', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
                        onTap: () {
                          Navigator.of(context).pop();
                          ref.read(authProvider.notifier).logout();
                        },
                      ),
                      const SizedBox(height: 12),
                    ],
                  ),
                )
              : null,
          body: SafeArea(
            top: false,
            child: Row(
              children: [
                if (isDesktop)
                  SingleChildScrollView(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(minHeight: constraints.maxHeight),
                      child: IntrinsicHeight(
                        child: NavigationRail(
                          selectedIndex: _selectedIndex,
                          onDestinationSelected: (index) => setState(() => _selectedIndex = index),
                          labelType: NavigationRailLabelType.all,
                          selectedIconTheme: const IconThemeData(color: Colors.indigo),
                          selectedLabelTextStyle: const TextStyle(color: Colors.indigo, fontWeight: FontWeight.bold, fontSize: 11),
                          unselectedLabelTextStyle: TextStyle(color: Colors.grey[700], fontSize: 11),
                          destinations: permittedTabs.map((tab) {
                            return NavigationRailDestination(
                              icon: Icon(tab.icon),
                              selectedIcon: Icon(tab.activeIcon),
                              label: Text(tab.label),
                            );
                          }).toList(),
                        ),
                      ),
                    ),
                  ),
                if (isDesktop) const VerticalDivider(thickness: 1, width: 1),
                Expanded(child: currentTab.widget),
              ],
            ),
          ),
        );
      },
    );
  }
}

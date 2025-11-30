import "package:flutter/material.dart";
import "package:go_router/go_router.dart";
import "package:gomate/screens/admin/sections/admins_section.dart";
import "package:gomate/screens/admin/sections/dashboard_section.dart";
import "package:gomate/screens/admin/sections/pair_requests_section.dart";
import "package:gomate/screens/admin/sections/transactions_section.dart";
import "package:gomate/screens/admin/sections/trips_section.dart";
import "package:gomate/screens/admin/sections/users_section.dart";
import "package:gomate/screens/admin/sections/vehicles_section.dart";
import "package:gomate/config/supabase_client.dart";

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  int _selectedIndex = 0;

  final List<_NavigationItem> _navigationItems = [
    const _NavigationItem(
      title: "Dashboard",
      icon: Icons.dashboard,
      widget: DashboardSection(),
    ),
    const _NavigationItem(
      title: "Users",
      icon: Icons.people,
      widget: UsersSection(),
    ),
    const _NavigationItem(
      title: "Trips",
      icon: Icons.directions_car,
      widget: TripsSection(),
    ),
    const _NavigationItem(
      title: "Vehicles",
      icon: Icons.local_taxi,
      widget: VehiclesSection(),
    ),
    const _NavigationItem(
      title: "Transactions",
      icon: Icons.payment,
      widget: TransactionsSection(),
    ),
    const _NavigationItem(
      title: "Admins",
      icon: Icons.admin_panel_settings,
      widget: AdminsSection(),
    ),
    const _NavigationItem(
      title: "Pair Requests",
      icon: Icons.connect_without_contact,
      widget: PairRequestsSection(),
    ),
  ];

  Future<void> _signOut() async {
    await supabase.auth.signOut();
    if (!mounted) return;
    context.go('/admin');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Row(
        children: [
          NavigationRail(
            extended: true,
            minExtendedWidth: 200,
            selectedIndex: _selectedIndex,
            onDestinationSelected: (int index) {
              setState(() {
                _selectedIndex = index;
              });
            },
            leading: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Image.asset(
                "assets/images/gomate-logo-o.png",
                height: 48,
              ),
            ),
            trailing: Padding(
              padding: const EdgeInsets.all(16.0),
              child: SizedBox(
                width: 168, // 200 (minExtendedWidth) - 32 (padding)
                child: ElevatedButton.icon(
                  onPressed: _signOut,
                  icon: const Icon(Icons.logout),
                  label: const Text("Sign Out"),
                ),
              ),
            ),
            destinations: _navigationItems
                .map(
                  (item) => NavigationRailDestination(
                    icon: Icon(item.icon),
                    label: Text(item.title),
                  ),
                )
                .toList(),
          ),
          const VerticalDivider(thickness: 1, width: 1),
          Expanded(
            child: _navigationItems[_selectedIndex].widget,
          ),
        ],
      ),
    );
  }
}

class _NavigationItem {
  final String title;
  final IconData icon;
  final Widget widget;

  const _NavigationItem({
    required this.title,
    required this.icon,
    required this.widget,
  });
}

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class DriverSettingsScreen extends StatelessWidget {
  final int driverId;

  const DriverSettingsScreen({
    super.key,
    required this.driverId,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Trip Settings"),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            if (Navigator.canPop(context)) {
              context.pop();
            } else {
              context.go('/trip-settings');
            }
          },
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildSection(
            context,
            title: "Trips",
            items: [
              _MenuItem(
                icon: Icons.list_alt,
                title: "View My Trips",
                onTap: () => context.push('/trips'),
              ),
              _MenuItem(
                icon: Icons.add_circle_outline,
                title: "Create New Trip",
                onTap: () => context.push('/add-trip'),
              ),
            ],
          ),
          const SizedBox(height: 24),
          _buildSection(
            context,
            title: "Vehicles",
            items: [
              _MenuItem(
                icon: Icons.directions_car,
                title: "My Vehicles",
                onTap: () => context.push('/vehicles'),
              ),
              _MenuItem(
                icon: Icons.add_circle_outline,
                title: "Add New Vehicle",
                onTap: () => context.push('/vehicles/add'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSection(
    BuildContext context, {
    required String title,
    required List<_MenuItem> items,
  }) {
    return Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const Divider(height: 1),
          ...items.map((item) => _buildMenuItem(context, item)),
        ],
      ),
    );
  }

  Widget _buildMenuItem(BuildContext context, _MenuItem item) {
    return ListTile(
      leading: Icon(item.icon),
      title: Text(item.title),
      trailing: const Icon(Icons.chevron_right),
      onTap: item.onTap,
    );
  }
}

class _MenuItem {
  final IconData icon;
  final String title;
  final VoidCallback onTap;

  const _MenuItem({
    required this.icon,
    required this.title,
    required this.onTap,
  });
}

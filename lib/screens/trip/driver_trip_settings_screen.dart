import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:gomate/utils/session.dart';
import 'package:provider/provider.dart';

class DriverTripSettingsScreen extends StatelessWidget {
  const DriverTripSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Trip Settings'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            if (Navigator.canPop(context)) {
              context.pop();
            } else {
              context.go('/');
            }
          },
        ),
      ),
      body: ListView(
        children: [
          ListTile(
            leading: Icon(
              Icons.people_outline,
              color: Theme.of(context).primaryColor,
            ),
            title: const Text('Passenger Requests'),
            subtitle: const Text('Manage trip requests from passengers'),
            trailing: Icon(
              Icons.chevron_right,
              color: Theme.of(context).primaryColor,
            ),
            onTap: () {
              final sessionProvider =
                  Provider.of<SessionProvider>(context, listen: false);
              final user = sessionProvider.currentUser();

              if (user != null) {
                context.push('/trip-pairs');
              }
            },
          ),
          const Divider(),
          ListTile(
            leading: Icon(
              Icons.directions_car_outlined,
              color: Theme.of(context).primaryColor,
            ),
            title: const Text('Manage Trips'),
            subtitle: const Text('View and edit your trips'),
            trailing: Icon(
              Icons.chevron_right,
              color: Theme.of(context).primaryColor,
            ),
            onTap: () {
              context.push('/trips');
            },
          ),
          const Divider(),
          ListTile(
            leading:
                Icon(Icons.car_repair, color: Theme.of(context).primaryColor),
            title: const Text('Vehicle Settings'),
            subtitle: const Text('Update your vehicle information'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              context.push('/vehicles');
            },
          ),
        ],
      ),
    );
  }
}

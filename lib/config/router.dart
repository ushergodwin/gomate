import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:gomate/models/models.dart';
import 'package:gomate/screens/about_us_screen.dart';
import 'package:gomate/screens/admin/admin_dashboard_screen.dart';
import 'package:gomate/screens/admin/admin_login_screen.dart';
import 'package:gomate/screens/auth/login_screen.dart';
import 'package:gomate/screens/auth/otp_verification_screen.dart';
import 'package:gomate/screens/auth/register_screen.dart';
import 'package:gomate/screens/help_and_support_screen.dart';
import 'package:gomate/screens/home/home_screen.dart';
import 'package:gomate/screens/home/tabs/profile_tab.dart';
import 'package:gomate/screens/payment/transaction_history_screen.dart';
import 'package:gomate/screens/privacy_policy_screen.dart';
import 'package:gomate/screens/activity/activity_detail_screen.dart';
import 'package:gomate/screens/activity/driver_activity_screen.dart';
import 'package:gomate/screens/wallet/wallet_setup_screen.dart';
import 'package:gomate/screens/wallet/wallet_dashboard_screen.dart';
import 'package:gomate/screens/wallet/withdrawal_request_screen.dart';
import 'package:gomate/screens/wallet/pin_reset_request_screen.dart';
import 'package:gomate/screens/wallet/pin_reset_verify_screen.dart';
import 'package:gomate/screens/wallet/pin_reset_set_pin_screen.dart';
import 'package:gomate/screens/profile/edit_address_screen.dart';
import 'package:gomate/screens/profile/edit_profile_screen.dart';
import 'package:gomate/screens/rating/driver_ratings_screen.dart';
import 'package:gomate/screens/rating/passenger_ratings_screen.dart';
import 'package:gomate/screens/trip/add_trip_screen.dart';
import 'package:gomate/screens/trip/driver_trip_settings_screen.dart';
import 'package:gomate/screens/trip/edit_trip_screen.dart';
import 'package:gomate/screens/trip/find_trips_screen.dart';
import 'package:gomate/screens/trip/start_trip_screen.dart';
import 'package:gomate/screens/trip/trip_details_screen.dart';
import 'package:gomate/screens/trip/trip_list_screen.dart';
import 'package:gomate/screens/trip/pair_requests_screen.dart';
import 'package:gomate/screens/vehicle/add_vehicle_screen.dart';
import 'package:gomate/screens/vehicle/edit_vehicle_screen.dart';
import 'package:gomate/screens/vehicle/vehicle_list_screen.dart';
import 'package:gomate/utils/session.dart';
import 'package:gomate/providers/wallet_provider.dart';
import 'package:gomate/widgets/driver_wallet_checker.dart';
import 'package:provider/provider.dart';

class AppRouter {
  final SessionProvider sessionProvider;

  AppRouter(this.sessionProvider);

  late final router = GoRouter(
    initialLocation: '/',
    redirect: _handleRedirect,
    routes: [
      // Public routes
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/register',
        builder: (context, state) {
          final phone = state.extra as String?;
          return RegisterScreen(phoneNumber: phone ?? '');
        },
      ),
      GoRoute(
        path: '/verify-otp',
        builder: (context, state) {
          final phone = state.extra as String?;
          return OtpVerificationScreen(phoneNumber: phone ?? '');
        },
      ),
      GoRoute(
        path: '/admin',
        builder: (context, state) => const AdminLoginScreen(),
      ),

      // Protected routes
      GoRoute(
        path: '/',
        builder: (context, state) => const HomeScreen(),
      ),
      GoRoute(
        path: '/home',
        builder: (context, state) => const HomeScreen(),
      ),
      GoRoute(
        path: '/edit-profile',
        builder: (context, state) {
          final user = sessionProvider.currentUser();
          return EditProfileScreen(user: user!);
        },
      ),
      GoRoute(
        path: '/edit-address',
        builder: (context, state) => const EditAddressScreen(),
      ),
      GoRoute(
        path: '/help',
        builder: (context, state) => const HelpAndSupportScreen(),
      ),
      GoRoute(
        path: '/about',
        builder: (context, state) => const AboutUsScreen(),
      ),
      GoRoute(
        path: '/my-account',
        builder: (context, state) => const ProfileTab(),
      ),

      // Trip routes
      GoRoute(
        path: '/trips',
        builder: (context, state) {
          final user = sessionProvider.currentUser();
          if (user == null || user.role != UserRole.driver) {
            return const Scaffold(
                body: Center(
                    child:
                        Text('You need to be a driver to access this page')));
          }
          return DriverWalletChecker(
            child: TripListScreen(driverId: user.driver!.id),
          );
        },
      ),
      GoRoute(
        path: '/add-trip',
        builder: (context, state) {
          final user = sessionProvider.currentUser();
          if (user == null || user.role != UserRole.driver) {
            return const Scaffold(
                body: Center(
                    child:
                        Text('You need to be a driver to access this page')));
          }
          return DriverWalletChecker(
            child: AddTripScreen(driverId: user.driver!.id),
          );
        },
      ),
      GoRoute(
        path: '/edit-trip/:id',
        builder: (context, state) {
          final trip = state.extra as Trip?;
          if (trip == null) {
            return const Scaffold(
                body: Center(child: Text('Trip information not available')));
          }
          return EditTripScreen(trip: trip);
        },
      ),
      GoRoute(
        path: '/find-trips',
        builder: (context, state) => const FindTripsScreen(),
      ),
      GoRoute(
        path: '/trips/show/:id',
        builder: (context, state) {
          final trip = state.extra as Trip?;
          if (trip == null) {
            return const Scaffold(
                body: Center(child: Text('Trip information not available')));
          }
          return TripDetailsScreen(trip: trip);
        },
      ),
      GoRoute(
        path: '/start-trip/:id',
        builder: (context, state) {
          final trip = state.extra as Trip?;
          if (trip == null) {
            return const Scaffold(
                body: Center(child: Text('Trip information not available')));
          }
          final user = sessionProvider.currentUser();
          if (user == null || user.role != UserRole.driver) {
            return const Scaffold(
                body: Center(
                    child:
                        Text('You need to be a driver to access this page')));
          }
          return DriverWalletChecker(
            child: StartTripScreen(trip: trip),
          );
        },
      ),
      GoRoute(
        path: '/trip-settings',
        builder: (context, state) {
          final user = sessionProvider.currentUser();
          if (user == null || user.role != UserRole.driver) {
            return const Scaffold(
                body: Center(
                    child:
                        Text('You need to be a driver to access this page')));
          }
          return const DriverWalletChecker(
            child: DriverTripSettingsScreen(),
          );
        },
      ),
      GoRoute(
        path: '/trip-pairs',
        builder: (context, state) => PairRequestsScreen(
          isDriver: false,
          userId: sessionProvider.currentUser()!.id,
        ),
      ),

      // Vehicle routes
      GoRoute(
        path: '/vehicles',
        builder: (context, state) {
          final user = sessionProvider.currentUser();
          if (user == null || user.role != UserRole.driver) {
            return const Scaffold(
                body: Center(
                    child:
                        Text('You need to be a driver to access this page')));
          }
          return DriverWalletChecker(
            child: VehicleListScreen(driverId: user.driver!.id),
          );
        },
      ),
      GoRoute(
        path: '/vehicles/add',
        builder: (context, state) {
          final user = sessionProvider.currentUser();
          if (user == null || user.role != UserRole.driver) {
            return const Scaffold(
                body: Center(
                    child:
                        Text('You need to be a driver to access this page')));
          }
          return DriverWalletChecker(
            child: AddVehicleScreen(driverId: user.driver!.id),
          );
        },
      ),
      GoRoute(
        path: '/vehicles/edit/:id',
        builder: (context, state) {
          final vehicle = state.extra as DriverVehicle?;
          if (vehicle == null) {
            return const Scaffold(
                body: Center(child: Text('Vehicle information not available')));
          }
          return EditVehicleScreen(vehicle: vehicle);
        },
      ),

      // Payment and rating routes
      GoRoute(
        path: '/payments/history',
        builder: (context, state) => const TransactionHistoryScreen(),
      ),
      GoRoute(
        path: '/driver-activity',
        builder: (context, state) => const DriverActivityScreen(),
      ),
      GoRoute(
        path: '/activity/:id',
        builder: (context, state) {
          final tripPair = state.extra as TripPair?;
          if (tripPair == null) {
            return Scaffold(
              appBar: AppBar(title: const Text('Activity Details')),
              body: const Center(
                child: Text('Activity information not available'),
              ),
            );
          }
          return ActivityDetailScreen(tripPair: tripPair);
        },
      ),

      // Wallet routes
      GoRoute(
        path: '/wallet',
        builder: (context, state) => const WalletDashboardScreen(),
      ),
      GoRoute(
        path: '/wallet/setup',
        builder: (context, state) => const WalletSetupScreen(),
      ),
      GoRoute(
        path: '/wallet/pin-reset',
        builder: (context, state) => const PinResetRequestScreen(),
      ),
      GoRoute(
        path: '/wallet/pin-reset/verify',
        builder: (context, state) => const PinResetVerifyScreen(),
      ),
      GoRoute(
        path: '/wallet/pin-reset/set-pin',
        builder: (context, state) => const PinResetSetPinScreen(),
      ),
      GoRoute(
        path: '/wallet/withdrawal-request',
        builder: (context, state) => const WithdrawalRequestScreen(),
      ),
      GoRoute(
        path: '/ratings/driver',
        builder: (context, state) {
          final user = sessionProvider.currentUser();
          if (user == null || user.role != UserRole.driver) {
            return Scaffold(
              appBar: AppBar(title: const Text('Driver Ratings')),
              body: const Center(
                child: Text('You need to be a driver to view ratings'),
              ),
            );
          }
          return const DriverWalletChecker(
            child: DriverRatingsScreen(),
          );
        },
      ),
      GoRoute(
        path: '/ratings/passenger',
        builder: (context, state) {
          final user = sessionProvider.currentUser();
          if (user == null || user.role != UserRole.passenger) {
            return Scaffold(
              appBar: AppBar(title: const Text('Passenger Ratings')),
              body: const Center(
                child: Text('You need to be a passenger to view ratings'),
              ),
            );
          }
          return const PassengerRatingsScreen();
        },
      ),
      GoRoute(
        path: '/privacy-policy',
        builder: (context, state) => const PrivacyPolicyScreen(),
      ),

      // Admin routes
      GoRoute(
        path: '/admin/dashboard',
        builder: (context, state) {
          final user = sessionProvider.currentUser();
          if (user == null || !user.isAdmin) {
            return const AdminLoginScreen();
          }
          return const AdminDashboardScreen();
        },
      ),
    ],
  );

  String? _handleRedirect(BuildContext context, GoRouterState state) {
    final user = sessionProvider.currentUser();
    final bool isLoggedIn = user != null;
    final bool isGoingToPublicRoute = state.matchedLocation == '/login' ||
        state.matchedLocation == '/register' ||
        state.matchedLocation == '/verify-otp' ||
        state.matchedLocation == '/admin' ||
        state.matchedLocation == '/wallet/setup';

    if (isGoingToPublicRoute) {
      if (isLoggedIn && state.matchedLocation != '/admin' && state.matchedLocation != '/wallet/setup') {
        return '/home';
      }
      return null;
    }

    if (!isLoggedIn) {
      return '/login';
    }

    // Check wallet for drivers (except on wallet setup page)
    if (user.role == UserRole.driver && state.matchedLocation != '/wallet/setup') {
      try {
        final walletProvider = Provider.of<WalletProvider>(context, listen: false);
        
        // If wallet hasn't been checked yet, allow navigation but it will be checked in HomeScreen
        if (!walletProvider.driverWalletChecked) {
          return null;
        }
        
        // If wallet has been checked and driver doesn't have one, redirect to setup
        if (!walletProvider.driverHasWallet) {
          return '/wallet/setup';
        }
      } catch (e) {
        // Provider not available yet, allow navigation (HomeScreen will check)
        return null;
      }
    }

    if (state.matchedLocation.startsWith('/admin')) {
      if (state.matchedLocation != '/admin' && !user.isAdmin) {
        return '/admin';
      }
      if (state.matchedLocation == '/admin' && user.isAdmin) {
        return '/admin/dashboard';
      }
    }

    return null;
  }
}

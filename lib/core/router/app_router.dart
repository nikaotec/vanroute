import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../providers/settings_provider.dart';
import '../providers/vehicle_provider.dart';
import '../../features/splash/presentation/splash_screen.dart';
import '../../features/splash/presentation/splash_screen.dart';
import '../../features/onboarding/presentation/onboarding_screen.dart';
import '../../features/vehicle/presentation/vehicle_profile_screen.dart';

import '../../features/map/presentation/map_screen.dart';
import '../../features/search/presentation/search_screen.dart';
import '../../features/poi/presentation/point_detail_screen.dart';
import '../../features/routing/presentation/route_screen.dart';
import '../../features/contribution/presentation/contribution_screen.dart';
import '../../features/offline/presentation/offline_downloads_screen.dart';
import '../../features/settings/presentation/settings_screen.dart';

/// App Router Configuration using GoRouter
class AppRouter {
  final SettingsProvider settingsProvider;
  final VehicleProvider vehicleProvider;

  AppRouter({required this.settingsProvider, required this.vehicleProvider});

  late final GoRouter router = GoRouter(
    initialLocation: '/',
    debugLogDiagnostics: true,
    redirect: (BuildContext context, GoRouterState state) {
      final isOnboardingCompleted = settingsProvider.onboardingCompleted;
      final hasVehicles = vehicleProvider.hasVehicles;
      final currentPath = state.matchedLocation;

      // Don't redirect if already on splash
      if (currentPath == '/') {
        return null;
      }

      // Redirect to onboarding if not completed
      if (!isOnboardingCompleted && currentPath != '/onboarding') {
        return '/onboarding';
      }

      // Redirect to vehicle creation if no vehicles
      if (isOnboardingCompleted &&
          !hasVehicles &&
          currentPath != '/vehicle/create') {
        return '/vehicle/create';
      }

      return null;
    },
    routes: [
      // Splash Screen
      GoRoute(
        path: '/',
        name: 'splash',
        builder: (context, state) => const SplashScreen(),
      ),

      // Onboarding Flow
      GoRoute(
        path: '/onboarding',
        name: 'onboarding',
        builder: (context, state) => const OnboardingScreen(),
      ),

      // Vehicle Management/Creation
      GoRoute(
        path: '/vehicle/create',
        name: 'vehicle-create',
        builder: (context, state) {
          final vehicleId = state.uri.queryParameters['id'];
          return VehicleProfileScreen(vehicleId: vehicleId);
        },
      ),

      // Main Map Screen (Home)
      GoRoute(
        path: '/home',
        name: 'home',
        builder: (context, state) => const MapScreen(),
        routes: [
          // Search
          GoRoute(
            path: 'search',
            name: 'search',
            builder: (context, state) => const SearchScreen(),
          ),

          // POI Detail
          GoRoute(
            path: 'poi/:id',
            name: 'poi-detail',
            builder: (context, state) {
              final poiId = state.pathParameters['id']!;
              return PointDetailScreen(poiId: poiId);
            },
          ),

          // Route Planning
          GoRoute(
            path: 'route',
            name: 'route',
            builder: (context, state) {
              final destinationId = state.uri.queryParameters['destination'];
              return RouteScreen(destinationId: destinationId);
            },
          ),

          // Contribution
          GoRoute(
            path: 'contribute',
            name: 'contribute',
            builder: (context, state) => const ContributionScreen(),
          ),

          // Offline Downloads
          GoRoute(
            path: 'offline',
            name: 'offline',
            builder: (context, state) => const OfflineDownloadsScreen(),
          ),

          // Settings
          GoRoute(
            path: 'settings',
            name: 'settings',
            builder: (context, state) => const SettingsScreen(),
            routes: [
              // Vehicle Management
              GoRoute(
                path: 'vehicles',
                name: 'settings-vehicles',
                builder: (context, state) =>
                    const SettingsScreen(initialTab: 0),
              ),
            ],
          ),
        ],
      ),
    ],
    errorBuilder: (context, state) => Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 64, color: Colors.red),
            const SizedBox(height: 16),
            Text(
              'Página não encontrada',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              state.uri.toString(),
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () => context.go('/home'),
              child: const Text('Voltar ao Início'),
            ),
          ],
        ),
      ),
    ),
  );
}

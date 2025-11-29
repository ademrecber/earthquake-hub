import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../user_dashboard/presentation/pages/simple_dashboard_page.dart';
import 'earthquake_tabs_page.dart';
import '../../../settings/presentation/pages/settings_page.dart';
import '../../../settings/presentation/bloc/settings_bloc.dart';
import '../../../map/presentation/pages/earthquake_map_page.dart';
import '../../../map/presentation/bloc/map_bloc.dart';
import '../../../map/map_injection.dart';
import '../../../premium/presentation/pages/premium_page.dart';
import '../../../../core/premium/premium_manager.dart';
import '../../../../core/utils/app_localizations.dart';

class EarthquakeHomePage extends StatefulWidget {
  const EarthquakeHomePage({super.key});

  @override
  State<EarthquakeHomePage> createState() => _EarthquakeHomePageState();
}

class _EarthquakeHomePageState extends State<EarthquakeHomePage> {
  int _selectedIndex = 0;

  final List<Widget> _pages = [
    const UserDashboardPage(),
    const EarthquakeTabsPage(),
    const PremiumPage(),
    BlocProvider(
      create: (context) => mapLocator<MapBloc>(),
      child: const EarthquakeMapPage(),
    ),
    const SettingsPage(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: BlocBuilder<SettingsBloc, SettingsState>(
          builder: (context, state) {
            String language = 'tr';
            if (state is SettingsLoaded) {
              language = state.settings.language;
            }
            return Text(AppLocalizations.translate('appTitle', language));
          },
        ),
      ),
      body: _pages[_selectedIndex],
      bottomNavigationBar: BlocBuilder<SettingsBloc, SettingsState>(
        builder: (context, state) {
          String language = 'tr';
          if (state is SettingsLoaded) {
            language = state.settings.language;
          }
          
          return StreamBuilder<bool>(
            stream: PremiumManager.instance.statusStream,
            initialData: PremiumManager.instance.isPremium,
            builder: (context, snapshot) {
              final isPremium = snapshot.data ?? false;
              
              return BottomNavigationBar(
                type: BottomNavigationBarType.fixed,
                currentIndex: _selectedIndex,
                selectedItemColor: Theme.of(context).brightness == Brightness.dark 
                    ? Colors.white 
                    : Theme.of(context).primaryColor,
                unselectedItemColor: Theme.of(context).brightness == Brightness.dark 
                    ? Colors.grey.shade400 
                    : Colors.grey,
                backgroundColor: Theme.of(context).scaffoldBackgroundColor,
                elevation: 8,
                onTap: (index) {
                  setState(() {
                    _selectedIndex = index;
                  });
                },
                items: [
                  BottomNavigationBarItem(
                    icon: const Icon(Icons.analytics_outlined),
                    activeIcon: const Icon(Icons.analytics),
                    label: AppLocalizations.translate('dashboard', language),
                  ),
                  BottomNavigationBarItem(
                    icon: const Icon(Icons.waves_outlined),
                    activeIcon: const Icon(Icons.waves),
                    label: AppLocalizations.translate('earthquakes', language),
                  ),
                  BottomNavigationBarItem(
                    icon: Center(
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          Container(
                            width: 32,
                            height: 32,
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              gradient: isPremium 
                                ? const LinearGradient(
                                    colors: [Colors.amber, Colors.orange, Colors.deepOrange],
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                  )
                                : LinearGradient(
                                    colors: [Colors.grey.shade300, Colors.grey.shade400],
                                  ),
                              borderRadius: BorderRadius.circular(12),
                              boxShadow: isPremium ? [
                                BoxShadow(
                                  color: Colors.amber.withValues(alpha: 0.3),
                                  blurRadius: 8,
                                  spreadRadius: 1,
                                ),
                              ] : null,
                            ),
                            child: Icon(
                              Icons.auto_awesome,
                              color: isPremium ? Colors.white : Colors.grey.shade600,
                              size: 18,
                            ),
                          ),
                          if (isPremium) ...[
                            Positioned(
                              top: 2,
                              right: 2,
                              child: Container(
                                width: 6,
                                height: 6,
                                decoration: const BoxDecoration(
                                  color: Colors.white,
                                  shape: BoxShape.circle,
                                ),
                              ),
                            ),
                          ]
                        ],
                      ),
                    ),
                    label: 'Premium',
                  ),
                  BottomNavigationBarItem(
                    icon: const Icon(Icons.map_outlined),
                    activeIcon: const Icon(Icons.map),
                    label: AppLocalizations.translate('map', language),
                  ),
                  BottomNavigationBarItem(
                    icon: const Icon(Icons.settings_outlined),
                    activeIcon: const Icon(Icons.settings),
                    label: AppLocalizations.translate('settings', language),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}

class EarthquakeListView extends StatelessWidget {
  const EarthquakeListView({super.key});

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.list, size: 64, color: Colors.grey),
          SizedBox(height: 16),
          Text('Deprem Listesi', style: TextStyle(fontSize: 18)),
          Text('Yakında gelecek...', style: TextStyle(color: Colors.grey)),
        ],
      ),
    );
  }
}



class NotificationsView extends StatelessWidget {
  const NotificationsView({super.key});

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.notifications, size: 64, color: Colors.grey),
          SizedBox(height: 16),
          Text('Bildirimler', style: TextStyle(fontSize: 18)),
          Text('Yakında gelecek...', style: TextStyle(color: Colors.grey)),
        ],
      ),
    );
  }
}

class SettingsView extends StatelessWidget {
  const SettingsView({super.key});

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.settings, size: 64, color: Colors.grey),
          SizedBox(height: 16),
          Text('Ayarlar', style: TextStyle(fontSize: 18)),
          Text('Yakında gelecek...', style: TextStyle(color: Colors.grey)),
        ],
      ),
    );
  }
}
import 'package:flutter/material.dart';
import '../../../earthquake_filter/domain/entities/country_entity.dart';

class ModernEarthquakeAppBar extends StatelessWidget implements PreferredSizeWidget {
  final CountryEntity country;
  final VoidCallback onFilterPressed;
  final VoidCallback onRefreshPressed;

  const ModernEarthquakeAppBar({
    super.key,
    required this.country,
    required this.onFilterPressed,
    required this.onRefreshPressed,
  });

  @override
  Widget build(BuildContext context) {
    return AppBar(
      elevation: 0,
      backgroundColor: Theme.of(context).colorScheme.surface,
      foregroundColor: Theme.of(context).colorScheme.onSurface,
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.primaryContainer,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              _getCountryFlag(country.code),
              style: const TextStyle(fontSize: 16),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              country.nameTr,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
      actions: [
        IconButton(
          icon: Icon(
            Icons.tune_rounded,
            color: Theme.of(context).colorScheme.primary,
          ),
          onPressed: onFilterPressed,
          tooltip: 'Filtreler',
        ),
        IconButton(
          icon: Icon(
            Icons.refresh_rounded,
            color: Theme.of(context).colorScheme.primary,
          ),
          onPressed: onRefreshPressed,
          tooltip: 'Yenile',
        ),
        const SizedBox(width: 8),
      ],
    );
  }

  String _getCountryFlag(String countryCode) {
    switch (countryCode) {
      case 'GLOBAL': return '🌍';
      case 'TR': return '🇹🇷';
      case 'US': return '🇺🇸';
      case 'JP': return '🇯🇵';
      case 'IT': return '🇮🇹';
      case 'GR': return '🇬🇷';
      case 'CL': return '🇨🇱';
      case 'MX': return '🇲🇽';
      case 'ID': return '🇮🇩';
      case 'PH': return '🇵🇭';
      case 'NZ': return '🇳🇿';
      case 'IR': return '🇮🇷';
      case 'CN': return '🇨🇳';
      case 'IN': return '🇮🇳';
      case 'AF': return '🇦🇫';
      case 'AL': return '🇦🇱';
      case 'PE': return '🇵🇪';
      case 'EC': return '🇪🇨';
      case 'GT': return '🇬🇹';
      case 'CR': return '🇨🇷';
      case 'PA': return '🇵🇦';
      default: return '🌍';
    }
  }

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);
}
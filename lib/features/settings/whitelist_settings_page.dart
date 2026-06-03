import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/models/secure_apps_config.dart';
import '../../core/providers/app_launcher_provider.dart';
import '../../core/theme/app_theme.dart';

/// Settings page for managing the application whitelist/blacklist.
class WhitelistSettingsPage extends StatelessWidget {
  const WhitelistSettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer2<SecureAppsConfig, AppLauncherProvider>(
      builder: (context, config, appProvider, _) {
        return SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header.
              Row(
                children: [
                  Icon(
                    Icons.security_rounded,
                    color: context.theme.accentBlue,
                    size: 24,
                  ),
                  const SizedBox(width: 12),
                  Text(
                    'Uygulama Güvenliği',
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Güvenlik duvarı modunu seçin ve izin verilen uygulamaları yönetin.',
                style: TextStyle(color: context.theme.textSecondary),
              ),
              const SizedBox(height: 24),

              // Filter mode selector.
              _buildFilterModeCard(context, config),
              const SizedBox(height: 24),

              // App list.
              Text(
                config.filterMode == FilterMode.whitelist
                    ? 'İzin Verilen Uygulamalar (Whitelist)'
                    : 'Engellenen Uygulamalar (Blacklist)',
                style: TextStyle(color: context.theme.textPrimary),
              ),
              const SizedBox(height: 12),

              // Current list.
              ...config.appList.map(
                (app) => _buildAppPermissionTile(context, config, app),
              ),

              if (config.appList.isEmpty)
                Container(
                  padding: const EdgeInsets.all(32),
                  decoration: BoxDecoration(
                    color: context.theme.surfaceMedium,
                    borderRadius: BorderRadius.circular(context.theme.radiusMd),
                    border: Border.all(color: context.theme.borderSubtle),
                  ),
                  child: Center(
                    child: Text(
                      'Henüz uygulama eklenmedi.',
                      style: TextStyle(color: context.theme.textMuted),
                    ),
                  ),
                ),

              const SizedBox(height: 24),

              // Add app button.
              _buildAddAppButton(context, config, appProvider),
            ],
          ),
        );
      },
    );
  }

  Widget _buildFilterModeCard(BuildContext context, SecureAppsConfig config) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.theme.surfaceMedium,
        borderRadius: BorderRadius.circular(context.theme.radiusMd),
        border: Border.all(color: context.theme.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Filtreleme Modu',
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: context.theme.textPrimary,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _buildModeButton(
                  context,
                  config,
                  FilterMode.whitelist,
                  Icons.check_circle_rounded,
                  'Whitelist',
                  'Sadece listedeki uygulamalar çalışır',
                  context.theme.accentGreen,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildModeButton(
                  context,
                  config,
                  FilterMode.blacklist,
                  Icons.block_rounded,
                  'Blacklist',
                  'Listedeki uygulamalar engellenir',
                  context.theme.accentRed,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildModeButton(
    BuildContext context,
    SecureAppsConfig config,
    FilterMode mode,
    IconData icon,
    String title,
    String subtitle,
    Color color,
  ) {
    final isSelected = config.filterMode == mode;
    return GestureDetector(
      onTap: () => config.setFilterMode(mode),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color:
              isSelected ? color.withOpacity(0.1) : context.theme.surfaceLight,
          borderRadius: BorderRadius.circular(context.theme.radiusSm),
          border: Border.all(
            color:
                isSelected
                    ? color.withOpacity(0.5)
                    : context.theme.borderSubtle,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Column(
          children: [
            Icon(
              icon,
              color: isSelected ? color : context.theme.textMuted,
              size: 28,
            ),
            const SizedBox(height: 8),
            Text(
              title,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: isSelected ? color : context.theme.textSecondary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: TextStyle(color: context.theme.textMuted),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAppPermissionTile(
    BuildContext context,
    SecureAppsConfig config,
    AppPermission app,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: context.theme.surfaceMedium,
        borderRadius: BorderRadius.circular(context.theme.radiusSm),
        border: Border.all(color: context.theme.borderSubtle),
      ),
      child: Row(
        children: [
          Icon(
            Icons.apps_rounded,
            size: 20,
            color: context.theme.textSecondary,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  app.name,
                  style: TextStyle(color: context.theme.textPrimary),
                ),
                Text(
                  app.executablePath,
                  style: TextStyle(color: context.theme.textMuted),
                ),
              ],
            ),
          ),
          // Sandbox toggle.
          _buildMiniToggle(
            context,
            'Sandbox',
            app.sandboxRequired,
            context.theme.accentPurple,
            (v) {
              config.updatePermission(app.executablePath, sandbox: v);
            },
          ),
          const SizedBox(width: 8),
          // Network toggle.
          _buildMiniToggle(
            context,
            'Ağ',
            app.networkAllowed,
            context.theme.accentCyan,
            (v) {
              config.updatePermission(app.executablePath, network: v);
            },
          ),
          const SizedBox(width: 8),
          // Remove button.
          IconButton(
            icon: Icon(Icons.close_rounded, color: context.theme.textMuted),
            onPressed: () => config.removeApp(app.executablePath),
            splashRadius: 16,
          ),
        ],
      ),
    );
  }

  Widget _buildMiniToggle(
    BuildContext context,
    String label,
    bool value,
    Color color,
    ValueChanged<bool> onChanged,
  ) {
    return Column(
      children: [
        Text(label, style: TextStyle(color: context.theme.textMuted)),
        const SizedBox(height: 2),
        SizedBox(
          height: 24,
          width: 40,
          child: FittedBox(
            child: Switch(
              value: value,
              onChanged: onChanged,
              activeColor: color,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildAddAppButton(
    BuildContext context,
    SecureAppsConfig config,
    AppLauncherProvider appProvider,
  ) {
    return OutlinedButton.icon(
      onPressed: () => _showAddAppDialog(context, config, appProvider),
      icon: const Icon(Icons.add_rounded),
      label: const Text('Uygulama Ekle'),
      style: OutlinedButton.styleFrom(
        foregroundColor: context.theme.accentBlue,
        side: BorderSide(color: context.theme.accentBlue),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      ),
    );
  }

  void _showAddAppDialog(
    BuildContext context,
    SecureAppsConfig config,
    AppLauncherProvider appProvider,
  ) {
    final availableApps =
        appProvider.apps
            .where((a) => !config.isInList(a.executablePath))
            .toList();

    showDialog(
      context: context,
      builder:
          (ctx) => AlertDialog(
            backgroundColor: context.theme.surfaceDark,
            title: const Text('Uygulama Seç'),
            content: SizedBox(
              width: 400,
              height: 400,
              child:
                  availableApps.isEmpty
                      ? Center(
                        child: Text(
                          'Tüm uygulamalar listede',
                          style: TextStyle(color: context.theme.textMuted),
                        ),
                      )
                      : ListView.builder(
                        itemCount: availableApps.length,
                        itemBuilder: (_, i) {
                          final app = availableApps[i];
                          return ListTile(
                            leading: Icon(
                              app.fallbackIcon,
                              color: context.theme.textSecondary,
                            ),
                            title: Text(
                              app.name,
                              style: TextStyle(
                                color: context.theme.textPrimary,
                              ),
                            ),
                            subtitle: Text(
                              app.category,
                              style: TextStyle(color: context.theme.textMuted),
                            ),
                            onTap: () {
                              config.addApp(
                                AppPermission(
                                  executablePath: app.executablePath,
                                  name: app.name,
                                ),
                              );
                              Navigator.pop(ctx);
                            },
                          );
                        },
                      ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('İptal'),
              ),
            ],
          ),
    );
  }
}

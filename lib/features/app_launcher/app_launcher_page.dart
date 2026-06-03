import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../core/providers/app_launcher_provider.dart';
import '../../core/models/app_entry.dart';

/// Application launcher page displaying discovered Windows applications
/// in a searchable, filterable grid. Double-click any app to launch it.
class AppLauncherPage extends StatelessWidget {
  const AppLauncherPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<AppLauncherProvider>(
      builder: (context, provider, _) {
        return Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header.
              _Header(
                appCount: provider.allApps.length,
                isLoading: provider.isLoading,
                onRefresh: provider.scanInstalledApps,
              ),
              const SizedBox(height: 16),

              // Search bar and category filter.
              _SearchAndFilter(
                query: provider.searchQuery,
                categories: provider.categories,
                selected: provider.selectedCategory,
                onSearch: provider.setSearchQuery,
                onCategory: provider.setCategory,
              ),
              const SizedBox(height: 16),

              // App grid.
              Expanded(child: _buildContent(context, provider)),
            ],
          ),
        );
      },
    );
  }

  Widget _buildContent(BuildContext context, AppLauncherProvider provider) {
    if (provider.isLoading) {
      return Center(
        child: CircularProgressIndicator(color: context.theme.primary),
      );
    }
    if (provider.error != null) {
      return Center(
        child: Text(
          provider.error!,
          style: TextStyle(color: context.theme.accentRed),
        ),
      );
    }
    if (provider.apps.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.search_off_rounded,
              size: 48,
              color: context.theme.outline,
            ),
            const SizedBox(height: 12),
            Text(
              'Sonuç bulunamadı',
              style: TextStyle(color: context.theme.outline, fontSize: 14),
            ),
          ],
        ),
      );
    }
    return GridView.builder(
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 160,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 0.9,
      ),
      itemCount: provider.apps.length,
      itemBuilder:
          (ctx, i) => _AppTile(
            app: provider.apps[i],
            onLaunch: () => provider.launchApp(provider.apps[i]),
          ),
    );
  }
}

class _Header extends StatelessWidget {
  final int appCount;
  final bool isLoading;
  final VoidCallback onRefresh;
  const _Header({
    required this.appCount,
    required this.isLoading,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Applications',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 4),
            Text(
              '$appCount apps discovered · Double-click to launch',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
        ),
        const Spacer(),
        _RefreshButton(isLoading: isLoading, onTap: onRefresh),
      ],
    );
  }
}

class _RefreshButton extends StatefulWidget {
  final bool isLoading;
  final VoidCallback onTap;
  const _RefreshButton({required this.isLoading, required this.onTap});
  @override
  State<_RefreshButton> createState() => _RefreshButtonState();
}

class _RefreshButtonState extends State<_RefreshButton> {
  bool _hover = false;
  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        onTap: widget.isLoading ? null : widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color:
                _hover
                    ? context.theme.surfaceHighest
                    : context.theme.surfaceHigh,
            borderRadius: BorderRadius.circular(context.theme.radiusSm),
            border: Border.all(color: context.theme.outlineVariant),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              widget.isLoading
                  ? SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: context.theme.primary,
                    ),
                  )
                  : Icon(
                    Icons.refresh,
                    size: 16,
                    color: context.theme.onSurfaceVariant,
                  ),
              const SizedBox(width: 8),
              Text(
                'Yenile',
                style: TextStyle(color: context.theme.onSurfaceVariant),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SearchAndFilter extends StatelessWidget {
  final String query;
  final List<String> categories;
  final String selected;
  final ValueChanged<String> onSearch;
  final ValueChanged<String> onCategory;
  const _SearchAndFilter({
    required this.query,
    required this.categories,
    required this.selected,
    required this.onSearch,
    required this.onCategory,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        // Search field.
        SizedBox(
          width: 300,
          height: 40,
          child: TextField(
            onChanged: onSearch,
            style: TextStyle(color: context.theme.onSurface),
            decoration: InputDecoration(
              hintText: 'Search applications...',
              hintStyle: TextStyle(color: context.theme.outline, fontSize: 13),
              prefixIcon: Icon(
                Icons.search,
                size: 16,
                color: context.theme.outline,
              ),
              filled: true,
              fillColor: context.theme.surfaceHigh,
              contentPadding: const EdgeInsets.symmetric(
                vertical: 0,
                horizontal: 12,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(context.theme.radiusSm),
                borderSide: BorderSide(color: context.theme.outlineVariant),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(context.theme.radiusSm),
                borderSide: BorderSide(color: context.theme.outlineVariant),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(context.theme.radiusSm),
                borderSide: BorderSide(color: context.theme.primary),
              ),
            ),
          ),
        ),
        const SizedBox(width: 16),
        // Category chips.
        Expanded(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children:
                  categories
                      .map(
                        (c) => Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: _CategoryChip(
                            label: c,
                            isSelected: c == selected,
                            onTap: () => onCategory(c),
                          ),
                        ),
                      )
                      .toList(),
            ),
          ),
        ),
      ],
    );
  }
}

class _CategoryChip extends StatefulWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;
  const _CategoryChip({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });
  @override
  State<_CategoryChip> createState() => _CategoryChipState();
}

class _CategoryChipState extends State<_CategoryChip> {
  bool _hover = false;
  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color:
                widget.isSelected
                    ? context.theme.primary.withOpacity(0.15)
                    : (_hover
                        ? context.theme.surfaceHighest
                        : context.theme.surfaceHigh),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color:
                  widget.isSelected
                      ? context.theme.primary.withOpacity(0.4)
                      : context.theme.outlineVariant,
            ),
          ),
          child: Text(
            widget.label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: widget.isSelected ? FontWeight.w600 : FontWeight.w400,
              color:
                  widget.isSelected
                      ? context.theme.primary
                      : context.theme.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }
}

/// Individual application tile with hover effect, double-click to launch,
/// and launch feedback (SnackBar + visual flash).
class _AppTile extends StatefulWidget {
  final AppEntry app;
  final Future<bool> Function() onLaunch;
  const _AppTile({required this.app, required this.onLaunch});
  @override
  State<_AppTile> createState() => _AppTileState();
}

class _AppTileState extends State<_AppTile> {
  bool _hover = false;
  bool _launching = false;

  Future<void> _handleLaunch() async {
    setState(() => _launching = true);
    final success = await widget.onLaunch();

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            success
                ? 'Launched: ${widget.app.name}'
                : 'Failed to launch: ${widget.app.name}',
          ),
          backgroundColor:
              success ? context.theme.accentGreen : context.theme.accentRed,
          duration: const Duration(seconds: 2),
        ),
      );
      await Future.delayed(const Duration(milliseconds: 300));
      if (mounted) setState(() => _launching = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        onDoubleTap: _handleLaunch,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          decoration: BoxDecoration(
            color:
                _launching
                    ? context.theme.accentGreen.withOpacity(0.15)
                    : _hover
                    ? context.theme.surfaceHighest
                    : context.theme.surfaceHigh,
            borderRadius: BorderRadius.circular(context.theme.radiusMd),
            border: Border.all(
              color:
                  _launching
                      ? context.theme.accentGreen.withOpacity(0.5)
                      : _hover
                      ? context.theme.primary.withOpacity(0.3)
                      : context.theme.outlineVariant,
            ),
            boxShadow:
                _hover
                    ? [
                      BoxShadow(
                        color: context.theme.primary.withOpacity(0.08),
                        blurRadius: 12,
                        offset: Offset(0, 4),
                      ),
                    ]
                    : null,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  gradient:
                      _hover
                          ? LinearGradient(
                            colors: [
                              context.theme.primary,
                              context.theme.primaryContainer,
                            ],
                          )
                          : null,
                  color: _hover ? null : context.theme.surfaceHigh,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  widget.app.fallbackIcon,
                  size: 24,
                  color: _hover ? Colors.white : context.theme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 10),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Text(
                  widget.app.name,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color:
                        _hover
                            ? context.theme.onSurface
                            : context.theme.onSurfaceVariant,
                  ),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                widget.app.category,
                style: TextStyle(color: context.theme.outline, fontSize: 10),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

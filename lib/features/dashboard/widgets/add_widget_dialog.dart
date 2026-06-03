import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/providers/dashboard_provider.dart';

/// Dialog for adding new widgets to the dashboard from the widget catalog.
class AddWidgetDialog extends StatelessWidget {
  final void Function(String type, String title) onAdd;
  const AddWidgetDialog({super.key, required this.onAdd});

  @override
  Widget build(BuildContext context) {
    final catalog = DashboardProvider.widgetCatalog;
    return Dialog(
      backgroundColor: context.theme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(context.theme.radiusLg),
        side: BorderSide(color: context.theme.outlineVariant),
      ),
      child: Container(
        width: 400,
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Add Widget', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 4),
            Text(
              'Select a widget to add to your dashboard',
              style: TextStyle(color: context.theme.outline),
            ),
            const SizedBox(height: 20),
            ...catalog.map(
              (w) => _CatalogItem(
                type: w['type'],
                title: w['title'],
                icon: w['icon'],
                onTap: () {
                  onAdd(w['type'], w['title']);
                  Navigator.pop(context);
                },
              ),
            ),
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(
                  'Cancel',
                  style: TextStyle(color: context.theme.outline),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CatalogItem extends StatefulWidget {
  final String type, title;
  final IconData icon;
  final VoidCallback onTap;
  const _CatalogItem({
    required this.type,
    required this.title,
    required this.icon,
    required this.onTap,
  });
  @override
  State<_CatalogItem> createState() => _CatalogItemState();
}

class _CatalogItemState extends State<_CatalogItem> {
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
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color:
                _hover
                    ? context.theme.surfaceHighest
                    : context.theme.surfaceHigh,
            borderRadius: BorderRadius.circular(context.theme.radiusSm),
            border: Border.all(
              color:
                  _hover
                      ? context.theme.primary.withOpacity(0.3)
                      : context.theme.outlineVariant,
            ),
          ),
          child: Row(
            children: [
              Icon(widget.icon, size: 20, color: context.theme.primary),
              const SizedBox(width: 12),
              Text(
                widget.title,
                style: TextStyle(color: context.theme.onSurface),
              ),
              const Spacer(),
              Icon(
                Icons.add_circle_outline_rounded,
                size: 18,
                color: _hover ? context.theme.primary : context.theme.outline,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

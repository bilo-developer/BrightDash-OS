import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../core/providers/notification_provider.dart';

/// Notification center with real provider-backed notifications.
class NotificationCenter extends StatefulWidget {
  final VoidCallback onClose;
  const NotificationCenter({super.key, required this.onClose});

  @override
  State<NotificationCenter> createState() => _NotificationCenterState();
}

class _NotificationCenterState extends State<NotificationCenter>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _slideAnim;
  late Animation<double> _fadeAnim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 280),
    );
    _slideAnim = Tween<double>(
      begin: 320,
      end: 0,
    ).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOutCubic));
    _fadeAnim = CurvedAnimation(parent: _ctrl, curve: Curves.easeOut);
    _ctrl.forward();

    // Mark all as read when opened
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<NotificationProvider>().markAllRead();
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _close() async {
    await _ctrl.reverse();
    widget.onClose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // Backdrop
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _close,
          child: FadeTransition(
            opacity: _fadeAnim,
            child: Container(color: Colors.black.withOpacity(0.15)),
          ),
        ),

        // Panel
        Positioned(
          top: 48,
          right: 12,
          bottom: 72,
          child: AnimatedBuilder(
            animation: _ctrl,
            builder: (_, child) => Transform.translate(
              offset: Offset(_slideAnim.value, 0),
              child: Opacity(opacity: _fadeAnim.value, child: child),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(context.theme.radiusXl),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 30, sigmaY: 30),
                child: Container(
                  width: 340,
                  decoration: BoxDecoration(
                    color: context.theme.surface.withOpacity(0.85),
                    borderRadius: BorderRadius.circular(context.theme.radiusXl),
                    border: Border.all(color: Colors.white.withOpacity(0.1)),
                    boxShadow: [
                      BoxShadow(color: Colors.black.withOpacity(0.4), blurRadius: 32),
                    ],
                  ),
                  child: Column(
                    children: [
                      // Header
                      _Header(
                        onClear: () => context.read<NotificationProvider>().clearAll(),
                      ),
                      // Notifications
                      Expanded(child: _NotificationList()),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _Header extends StatelessWidget {
  final VoidCallback onClear;
  const _Header({required this.onClear});

  @override
  Widget build(BuildContext context) {
    final unread = context.watch<NotificationProvider>().unreadCount;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Text(
                'Bildirimler',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: context.theme.onSurface,
                ),
              ),
              if (unread > 0) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: context.theme.primaryContainer,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '$unread',
                    style: const TextStyle(fontSize: 11, color: Colors.white, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ],
          ),
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onClear,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                border: Border.all(color: context.theme.outlineVariant),
                borderRadius: BorderRadius.circular(context.theme.radiusMd),
              ),
              child: Text(
                'Temizle',
                style: TextStyle(fontSize: 12, color: context.theme.onSurfaceVariant),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NotificationList extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Consumer<NotificationProvider>(
      builder: (context, provider, _) {
        final notifications = provider.notifications;
        
        if (notifications.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.notifications_none_rounded, size: 48, color: context.theme.outline.withOpacity(0.3)),
                const SizedBox(height: 12),
                Text(
                  'Bildirim yok',
                  style: TextStyle(fontSize: 14, color: context.theme.outline),
                ),
              ],
            ),
          );
        }

        // Group by category
        final grouped = <String, List<SystemNotification>>{};
        for (final n in notifications) {
          grouped.putIfAbsent(n.category, () => []).add(n);
        }

        return ListView(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          children: [
            for (final entry in grouped.entries) ...[
              // Category header
              Padding(
                padding: const EdgeInsets.only(top: 8, bottom: 8),
                child: Row(
                  children: [
                    Icon(
                      entry.value.first.icon,
                      size: 14,
                      color: context.theme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      entry.key,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: context.theme.onSurfaceVariant,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
              ),
              // Items
              ...entry.value.map((notif) => Dismissible(
                key: Key(notif.id),
                direction: DismissDirection.endToStart,
                onDismissed: (_) => provider.removeNotification(notif.id),
                background: Container(
                  alignment: Alignment.centerRight,
                  padding: const EdgeInsets.only(right: 16),
                  decoration: BoxDecoration(
                    color: context.theme.accentRed.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(context.theme.radiusLg),
                  ),
                  child: Icon(Icons.delete_outline, color: context.theme.accentRed, size: 20),
                ),
                child: Container(
                  margin: const EdgeInsets.only(bottom: 6),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: notif.isRead
                        ? context.theme.surfaceHigh
                        : context.theme.primaryContainer.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(context.theme.radiusLg),
                    border: Border.all(
                      color: notif.isRead
                          ? context.theme.outlineVariant.withOpacity(0.5)
                          : context.theme.primaryContainer.withOpacity(0.2),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              notif.title,
                              style: TextStyle(
                                color: context.theme.onSurface,
                                fontWeight: notif.isRead ? FontWeight.normal : FontWeight.w600,
                              ),
                            ),
                          ),
                          Text(
                            notif.timeAgo,
                            style: TextStyle(fontSize: 11, color: context.theme.outline),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        notif.body,
                        style: TextStyle(fontSize: 13, color: context.theme.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
              )),
            ],
          ],
        );
      },
    );
  }
}

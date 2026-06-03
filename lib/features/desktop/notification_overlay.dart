import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../core/providers/notification_provider.dart';

class NotificationOverlay extends StatefulWidget {
  const NotificationOverlay({super.key});

  @override
  State<NotificationOverlay> createState() => _NotificationOverlayState();
}

class _NotificationOverlayState extends State<NotificationOverlay> {
  final List<_ToastData> _toasts = [];
  StreamSubscription? _sub;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _sub = context.read<NotificationProvider>().onNewNotification.listen((notif) {
        if (!mounted) return;
        _showToast(notif);
      });
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  void _showToast(SystemNotification notif) {
    // Avoid spam: max 3 toasts at a time
    if (_toasts.length >= 3) {
      _toasts.removeLast();
    }
    
    final toast = _ToastData(notif: notif);
    setState(() => _toasts.insert(0, toast));

    // Auto dismiss after 4 seconds
    Future.delayed(const Duration(seconds: 4), () {
      if (mounted && _toasts.contains(toast)) {
        setState(() {
          toast.isClosing = true;
        });
        Future.delayed(const Duration(milliseconds: 300), () {
          if (mounted) setState(() => _toasts.remove(toast));
        });
      }
    });
  }

  void _dismissToast(_ToastData toast) {
    setState(() => toast.isClosing = true);
    Future.delayed(const Duration(milliseconds: 300), () {
      if (mounted) setState(() => _toasts.remove(toast));
    });
  }

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: 48,
      right: 16,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisSize: MainAxisSize.min,
        children: _toasts.map((toast) {
          return AnimatedOpacity(
            key: ValueKey(toast.notif.id),
            duration: const Duration(milliseconds: 300),
            opacity: toast.isClosing ? 0.0 : 1.0,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOutCubic,
              margin: const EdgeInsets.only(bottom: 8),
              transform: Matrix4.translationValues(toast.isClosing ? 100 : 0, 0, 0),
              child: GestureDetector(
                onTap: () => _dismissToast(toast),
                child: Container(
                  width: 320,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: context.theme.surfaceHigh.withOpacity(0.95),
                    borderRadius: BorderRadius.circular(context.theme.radiusLg),
                    border: Border.all(color: context.theme.outlineVariant.withOpacity(0.5)),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.3),
                        blurRadius: 20,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(toast.notif.icon, color: context.theme.onSurfaceVariant, size: 24),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              toast.notif.title,
                              style: TextStyle(
                                color: context.theme.onSurface,
                                fontWeight: FontWeight.w600,
                                fontSize: 14,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              toast.notif.body,
                              style: TextStyle(
                                color: context.theme.onSurfaceVariant,
                                fontSize: 13,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _ToastData {
  final SystemNotification notif;
  bool isClosing = false;
  _ToastData({required this.notif});
}

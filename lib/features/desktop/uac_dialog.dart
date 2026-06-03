import 'dart:ui';
import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';

class UacDialog extends StatefulWidget {
  final String actionDescription;

  const UacDialog({super.key, required this.actionDescription});

  static Future<String?> show(BuildContext context, String actionDescription) {
    return showDialog<String>(
      context: context,
      barrierDismissible: false,
      useRootNavigator: true,
      barrierColor: Colors.black.withOpacity(0.4),
      builder: (ctx) => UacDialog(actionDescription: actionDescription),
    );
  }

  @override
  State<UacDialog> createState() => _UacDialogState();
}

class _UacDialogState extends State<UacDialog> with SingleTickerProviderStateMixin {
  final _passCtrl = TextEditingController();
  final _focusNode = FocusNode();
  bool _obscure = true;
  bool _isChecking = false;

  late AnimationController _animCtrl;
  late Animation<double> _scaleAnim;
  late Animation<double> _fadeAnim;

  @override
  void initState() {
    super.initState();
    _focusNode.requestFocus();
    
    _animCtrl = AnimationController(
      vsync: this, 
      duration: const Duration(milliseconds: 300)
    );
    _scaleAnim = Tween<double>(begin: 0.95, end: 1.0).animate(
      CurvedAnimation(parent: _animCtrl, curve: Curves.easeOutCubic)
    );
    _fadeAnim = CurvedAnimation(parent: _animCtrl, curve: Curves.easeIn);
    
    _animCtrl.forward();
  }

  @override
  void dispose() {
    _passCtrl.dispose();
    _focusNode.dispose();
    _animCtrl.dispose();
    super.dispose();
  }

  void _submit() {
    final pass = _passCtrl.text.trim();
    if (pass.isEmpty) return;

    setState(() => _isChecking = true);

    // Simulate checking delay to look native
    Future.delayed(const Duration(milliseconds: 600), () {
      if (mounted) {
        Navigator.of(context).pop(pass);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Stack(
        children: [
          // Background Blur Replacement (to prevent GPU crashes)
          Positioned.fill(
            child: Container(
              color: Colors.black.withOpacity(0.4),
            ),
          ),
          
          // Dialog Content
          Center(
            child: AnimatedBuilder(
              animation: _animCtrl,
              builder: (context, child) {
                return Transform.scale(
                  scale: _scaleAnim.value,
                  child: Opacity(
                    opacity: _fadeAnim.value,
                    child: child,
                  ),
                );
              },
              child: Container(
                width: 420,
                padding: const EdgeInsets.all(32),
                decoration: BoxDecoration(
                  color: context.theme.surfaceHigh.withOpacity(0.9),
                  borderRadius: BorderRadius.circular(context.theme.radiusXl),
                  border: Border.all(color: Colors.white.withOpacity(0.1)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.5),
                      blurRadius: 40,
                      offset: const Offset(0, 20),
                    )
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Shield Icon
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: context.theme.primaryContainer.withOpacity(0.1),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.shield_rounded,
                        size: 48,
                        color: context.theme.primaryContainer,
                      ),
                    ),
                    const SizedBox(height: 24),
                    
                    Text(
                      'Yetkilendirme Gerekiyor',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: context.theme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      widget.actionDescription,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 14,
                        color: context.theme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 24),
                    
                    // User Info
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        CircleAvatar(
                          radius: 16,
                          backgroundColor: context.theme.surfaceLow,
                          child: Icon(Icons.person, size: 18, color: context.theme.outline),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          'Yönetici',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: context.theme.onSurface,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    
                    // Password Field
                    TextField(
                      controller: _passCtrl,
                      focusNode: _focusNode,
                      obscureText: _obscure,
                      style: TextStyle(color: context.theme.onSurface),
                      onSubmitted: (_) => _submit(),
                      decoration: InputDecoration(
                        hintText: 'Şifrenizi girin',
                        hintStyle: TextStyle(color: context.theme.outline),
                        filled: true,
                        fillColor: context.theme.surface.withOpacity(0.5),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(context.theme.radiusMd),
                          borderSide: BorderSide.none,
                        ),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        suffixIcon: GestureDetector(
                          onTap: () => setState(() => _obscure = !_obscure),
                          child: Icon(
                            _obscure ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                            color: context.theme.outline,
                            size: 20,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 32),
                    
                    // Actions
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton(
                          onPressed: () => Navigator.of(context).pop(null),
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(context.theme.radiusMd)),
                          ),
                          child: Text(
                            'İptal',
                            style: TextStyle(color: context.theme.outline, fontSize: 14),
                          ),
                        ),
                        const SizedBox(width: 12),
                        ElevatedButton(
                          onPressed: _isChecking ? null : _submit,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: context.theme.primaryContainer,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(context.theme.radiusMd)),
                            elevation: 0,
                          ),
                          child: _isChecking
                              ? SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(strokeWidth: 2, color: context.theme.onPrimary),
                                )
                              : const Text(
                                  'Onayla',
                                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                                ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

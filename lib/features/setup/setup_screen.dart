import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';

class SetupScreen extends StatefulWidget {
  final VoidCallback onComplete;

  const SetupScreen({super.key, required this.onComplete});

  @override
  State<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends State<SetupScreen> {
  bool _installVivaldi = true;
  bool _installTelegram = true;
  bool _installFlameshot = true;

  bool _isInstalling = false;
  double _progress = 0;
  String _statusMessage = "Sisteminiz hazırlanıyor...";

  Future<void> _startInstall() async {
    setState(() {
      _isInstalling = true;
      _statusMessage = "Uygulama depoları güncelleniyor...";
      _progress = 0.1;
    });

    try {
      if (Platform.isLinux) {
        try {
          // Run apt update (ignore errors if no internet)
          final updateProc = await Process.run('sudo', ['env', 'DEBIAN_FRONTEND=noninteractive', 'apt-get', 'update', '-q']);
          if (updateProc.exitCode != 0) {
            debugPrint("Ağ bağlantısı yok veya depo güncellenemedi: ${updateProc.stderr}");
          }

          setState(() {
            _progress = 0.3;
            _statusMessage = "Seçilen uygulamalar indiriliyor ve kuruluyor...\nBu işlem internet hızınıza bağlı olarak birkaç dakika sürebilir.";
          });

          // Build package list
          List<String> packages = [];
          if (_installVivaldi) packages.add('vivaldi-stable');
          if (_installTelegram) packages.add('telegram-desktop');
          if (_installFlameshot) packages.add('flameshot');

          if (packages.isNotEmpty) {
            final process = await Process.run(
              'sudo',
              [
                'env',
                'DEBIAN_FRONTEND=noninteractive',
                'apt-get',
                'install',
                '-y',
                '-q',
                '-o', 'Dpkg::Options::=--force-confdef',
                '-o', 'Dpkg::Options::=--force-confold',
                ...packages
              ],
            );
            
            if (process.exitCode != 0) {
              debugPrint("Kurulum başarısız oldu (internet yoksa normaldir): ${process.stderr}");
            }
          }
        } catch(e) {
          debugPrint("Paket kurulum hatası: $e");
        }

        // Create the setup_complete file
        try {
          final home = Platform.environment['HOME'] ?? '/home/brightdash';
          final dir = Directory('$home/.config/brightdash');
          if (!await dir.exists()) {
            await dir.create(recursive: true);
          }
          await File('${dir.path}/setup_complete').writeAsString('done');
        } catch(e) {
          debugPrint("Config dosyası oluşturulamadı: $e");
        }
      } else {
        // Mock installation for testing on Windows
        await Future.delayed(const Duration(seconds: 2));
      }

      setState(() {
        _progress = 1.0;
        _statusMessage = "Kurulum tamamlandı! BrightDash OS başlıyor...";
      });

      await Future.delayed(const Duration(seconds: 1));
      widget.onComplete();

    } catch (e) {
      setState(() {
        _statusMessage = "Bir hata oluştu: $e\nLütfen yeniden başlatın.";
        _isInstalling = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.theme.background,
      body: Center(
        child: Container(
          width: 600,
          padding: const EdgeInsets.all(40),
          decoration: BoxDecoration(
            color: context.theme.surface,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: context.theme.outlineVariant, width: 1),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.5),
                blurRadius: 30,
                offset: const Offset(0, 15),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.settings_suggest_rounded, size: 48, color: context.theme.primary),
                  const SizedBox(width: 16),
                  Text(
                    'BrightDash OS Kurulum',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w600,
                      color: context.theme.textPrimary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                'Sisteme ilk kez giriş yapıyorsunuz. İş akışınız için gerekli olan uygulamaları seçerek kurulumu başlatabilirsiniz.',
                style: TextStyle(
                  fontSize: 16,
                  color: context.theme.textSecondary,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 32),
              
              if (!_isInstalling) ...[
                _buildCheckbox(
                  'Vivaldi Browser',
                  'Gelişmiş web tarayıcısı',
                  Icons.public,
                  _installVivaldi,
                  (v) => setState(() => _installVivaldi = v ?? true),
                ),
                _buildCheckbox(
                  'Telegram',
                  'Güvenli anlık mesajlaşma',
                  Icons.telegram,
                  _installTelegram,
                  (v) => setState(() => _installTelegram = v ?? true),
                ),
                _buildCheckbox(
                  'Flameshot (Ekran Görüntüsü)',
                  'Lightshot benzeri gelişmiş ekran alıntısı aracı',
                  Icons.crop,
                  _installFlameshot,
                  (v) => setState(() => _installFlameshot = v ?? true),
                ),
                const SizedBox(height: 40),
                Align(
                  alignment: Alignment.centerRight,
                  child: ElevatedButton(
                    onPressed: _startInstall,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: context.theme.primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 20),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: const Text('Seçilenleri Kur ve Başla', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  ),
                ),
              ] else ...[
                // Installing State
                Center(
                  child: Column(
                    children: [
                      CircularProgressIndicator(
                        value: _progress > 0 ? _progress : null,
                        color: context.theme.primary,
                        backgroundColor: context.theme.outlineVariant,
                      ),
                      const SizedBox(height: 24),
                      Text(
                        _statusMessage,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 16,
                          color: context.theme.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ]
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCheckbox(String title, String subtitle, IconData icon, bool value, ValueChanged<bool?> onChanged) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: context.theme.outlineVariant.withOpacity(0.3),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: context.theme.outlineVariant, width: 1),
      ),
      child: CheckboxListTile(
        value: value,
        onChanged: onChanged,
        title: Text(title, style: TextStyle(color: context.theme.textPrimary, fontWeight: FontWeight.w500)),
        subtitle: Text(subtitle, style: TextStyle(color: context.theme.textSecondary, fontSize: 13)),
        secondary: Icon(icon, color: context.theme.primary),
        activeColor: context.theme.primary,
        checkColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      ),
    );
  }
}

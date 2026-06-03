import 'dart:io';
import 'dart:convert';
import 'package:flutter/foundation.dart';

class PrivilegeService {
  /// UI katmanı (örneğin AppShell) bu callback'i tanımlayacak.
  /// İşlem için gereken şifreyi (String) döndürmeli veya iptal edildiyse null dönmeli.
  static Future<String?> Function(String actionDescription)? requestPasswordDialog;

  /// Verilen komutu sudo ile (yetkili olarak) çalıştırır.
  /// Kullanıcıya "UAC" (Kullanıcı Hesabı Denetimi) ekranı çıkararak şifre sorar.
  static Future<ProcessResult> runAsRoot(
    List<String> command, {
    required String actionDescription,
  }) async {
    if (!Platform.isLinux) {
      debugPrint('Mock Yetkili İşlem: \${command.join(' ')}');
      // Sahte bekleme süresi ve başarılı sonuç (Windows/Mac üzerinde test için)
      await Future.delayed(const Duration(seconds: 1));
      return ProcessResult(0, 0, 'Mock success', '');
    }

    if (requestPasswordDialog == null) {
      throw Exception('Yetkilendirme arayüzü (UAC) yapılandırılmamış!');
    }

    // Flutter arayüzünden şifreyi iste
    final password = await requestPasswordDialog!(actionDescription);
    
    if (password == null || password.isEmpty) {
      return ProcessResult(0, 126, '', 'Kullanıcı yetkilendirmeyi iptal etti.');
    }

    try {
      final sudoArgs = ['-S', ...command];
      
      final process = await Process.start('sudo', sudoArgs);
      
      // Şifreyi sudo'ya stdin üzerinden yolla
      process.stdin.writeln(password);
      await process.stdin.close();

      final stdoutFuture = utf8.decodeStream(process.stdout);
      final stderrFuture = utf8.decodeStream(process.stderr);

      final exitCode = await process.exitCode;
      final out = await stdoutFuture;
      final err = await stderrFuture;

      return ProcessResult(process.pid, exitCode, out, err);
    } catch (e) {
      return ProcessResult(0, -1, '', e.toString());
    }
  }
}

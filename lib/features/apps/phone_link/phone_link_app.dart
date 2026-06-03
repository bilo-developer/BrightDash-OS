import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../../core/theme/app_theme.dart';

class PhoneLinkApp extends StatefulWidget {
  const PhoneLinkApp({super.key});

  @override
  State<PhoneLinkApp> createState() => _PhoneLinkAppState();
}

class _PhoneLinkAppState extends State<PhoneLinkApp> {
  HttpServer? _server;
  String? _ipAddress;
  int _port = 8080;
  bool _isRunning = false;
  String _statusMessage = 'Sunucu başlatılıyor...';
  List<String> _recentTransfers = [];

  @override
  void initState() {
    super.initState();
    _startServer();
  }

  @override
  void dispose() {
    _server?.close(force: true);
    super.dispose();
  }

  Future<void> _startServer() async {
    try {
      // Find local IP
      final interfaces = await NetworkInterface.list(
        type: InternetAddressType.IPv4,
        includeLinkLocal: false,
      );
      
      String? ip;
      // 1. Try to find a standard local IP (192.168.x.x) and ignore virtual/VPN adapters
      for (var interface in interfaces) {
        final name = interface.name.toLowerCase();
        if (name.contains('veth') || name.contains('vpn') || name.contains('virtual') || name.contains('wsl')) continue;
        
        for (var addr in interface.addresses) {
          if (addr.address.startsWith('192.168.')) {
            ip = addr.address;
            break;
          }
        }
        if (ip != null) break;
      }
      
      // 2. Fallback to any non-virtual adapter
      if (ip == null) {
        for (var interface in interfaces) {
          final name = interface.name.toLowerCase();
          if (name.contains('veth') || name.contains('vpn') || name.contains('virtual') || name.contains('wsl')) continue;
          if (interface.addresses.isNotEmpty) {
            ip = interface.addresses.first.address;
            break;
          }
        }
      }
      
      // 3. Absolute fallback
      ip ??= interfaces.isNotEmpty ? interfaces.first.addresses.first.address : null;

      if (ip == null) {
        setState(() {
          _statusMessage = 'Ağ bağlantısı bulunamadı.\nLütfen Wi-Fi ağına bağlanın.';
        });
        return;
      }

      // Start HTTP server
      _server = await HttpServer.bind(InternetAddress.anyIPv4, _port);
      _ipAddress = ip;
      _isRunning = true;
      _statusMessage = 'Sunucu aktif. Telefonunuzdan bağlanabilirsiniz.';
      setState(() {});

      _listenToRequests();
    } catch (e) {
      setState(() {
        _statusMessage = 'Sunucu başlatılamadı: $e';
      });
    }
  }

  void _addTransferLog(String msg) {
    if (!mounted) return;
    setState(() {
      _recentTransfers.insert(0, "${DateTime.now().toLocal().toString().split('.')[0]} - $msg");
      if (_recentTransfers.length > 20) _recentTransfers.removeLast();
    });
  }

  String get _downloadsDir {
    if (Platform.isWindows) {
      final userProfile = Platform.environment['USERPROFILE'];
      return userProfile != null ? "$userProfile\\Downloads" : "C:\\\\";
    }
    return Platform.environment['HOME'] != null 
        ? "${Platform.environment['HOME']}/Downloads"
        : "C:\\\\";
  }

  Future<void> _listenToRequests() async {
    if (_server == null) return;

    await for (HttpRequest request in _server!) {
      final path = request.uri.path;
      final response = request.response;

      try {
        // CORS Headers for safety
        response.headers.add('Access-Control-Allow-Origin', '*');
        response.headers.add('Access-Control-Allow-Methods', 'GET, POST, OPTIONS');
        response.headers.add('Access-Control-Allow-Headers', 'Origin, Content-Type, Accept');

        if (request.method == 'OPTIONS') {
          response.statusCode = 200;
          await response.close();
          return;
        }

        if (request.method == 'GET' && path == '/') {
          response.headers.contentType = ContentType.html;
          response.write(_getHtmlContent());
          await response.close();
        } 
        else if (request.method == 'GET' && path == '/files') {
          final dir = Directory(_downloadsDir);
          if (!await dir.exists()) await dir.create(recursive: true);
          
          final files = dir.listSync()
            .whereType<File>()
            .map((e) => e.path.split(Platform.pathSeparator).last)
            .toList();
            
          response.headers.contentType = ContentType.json;
          response.write(jsonEncode(files));
          await response.close();
        }
        else if (request.method == 'GET' && path.startsWith('/download/')) {
          final fileName = Uri.decodeComponent(path.substring('/download/'.length));
          final file = File('$_downloadsDir${Platform.pathSeparator}$fileName');
          
          if (await file.exists()) {
            _addTransferLog('Gönderildi: $fileName');
            response.headers.contentType = ContentType.binary;
            response.headers.add('Content-Disposition', 'attachment; filename="$fileName"');
            await response.addStream(file.openRead());
          } else {
            response.statusCode = 404;
            response.write('Dosya bulunamadı');
          }
          await response.close();
        }
        else if (request.method == 'POST' && path == '/upload') {
          final fileName = Uri.decodeComponent(request.uri.queryParameters['name'] ?? 'unknown_file');
          final dir = Directory(_downloadsDir);
          if (!await dir.exists()) await dir.create(recursive: true);
          
          final file = File('$_downloadsDir${Platform.pathSeparator}$fileName');
          final sink = file.openWrite();
          await sink.addStream(request);
          await sink.flush();
          await sink.close();
          
          _addTransferLog('Alındı: $fileName');
          response.statusCode = 200;
          response.write('OK');
          await response.close();
        }
        else {
          response.statusCode = 404;
          response.write('Not found');
          await response.close();
        }
      } catch (e) {
        debugPrint('Server error: $e');
        _addTransferLog('HATA: $e');
        try {
          response.statusCode = 500;
          response.write(e.toString());
          await response.close();
        } catch (_) {}
      }
    }
  }

  String _getHtmlContent() {
    return r'''
<!DOCTYPE html>
<html>
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width, initial-scale=1, maximum-scale=1">
<title>BrightDash Telefon Bağlantısı</title>
<style>
  body { font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, sans-serif; background: #0A0A0A; color: #fff; margin:0; padding:20px; }
  .card { background: #1A1A1A; border-radius: 20px; padding: 24px; margin-bottom: 24px; box-shadow: 0 10px 30px rgba(0,0,0,0.5); border: 1px solid rgba(255,255,255,0.05); }
  .btn { background: linear-gradient(135deg, #0078D4, #7E57C2); color: white; border: none; padding: 16px 24px; border-radius: 12px; width: 100%; font-size: 16px; font-weight: 600; cursor: pointer; display: block; box-sizing: border-box; text-align:center;}
  .btn:active { opacity: 0.8; }
  .file-item { display: flex; justify-content: space-between; padding: 16px 0; border-bottom: 1px solid rgba(255,255,255,0.1); align-items: center;}
  .file-item:last-child { border-bottom: none; padding-bottom: 0; }
  .file-item a { background: rgba(255,255,255,0.1); color: #fff; text-decoration: none; font-size: 14px; padding: 8px 16px; border-radius: 8px; font-weight: 500;}
  h2 { margin-top: 0; font-size: 20px; color: #eee; font-weight: 600; margin-bottom: 20px;}
  input[type="file"] { display: none; }
  .header { text-align: center; margin-bottom: 30px; }
  .header h1 { font-size: 24px; margin: 0; background: linear-gradient(135deg, #0078D4, #7E57C2); -webkit-background-clip: text; -webkit-text-fill-color: transparent;}
  .status { margin-top: 15px; font-size: 14px; color: #888; text-align: center; height: 20px; }
</style>
</head>
<body>
  <div class="header">
    <h1>BrightDash OS</h1>
    <p style="color:#666; margin-top:5px; font-size:14px;">Telefon Bağlantısı Aktif</p>
  </div>

  <div class="card">
    <h2>PC'ye Dosya Gönder</h2>
    <label class="btn">
      Dosya Seç & Gönder
      <input type="file" id="filePicker" multiple>
    </label>
    <div id="status" class="status"></div>
  </div>
  
  <div class="card">
    <h2>PC'den İndir</h2>
    <div id="fileList"><div style="color:#666; text-align:center;">Yükleniyor...</div></div>
  </div>

<script>
  document.getElementById('filePicker').addEventListener('change', async (e) => {
    const files = e.target.files;
    if (files.length === 0) return;
    
    const status = document.getElementById('status');
    let successCount = 0;
    
    for (let i=0; i<files.length; i++) {
      const file = files[i];
      status.innerText = `${i+1}/${files.length}: ${file.name} gönderiliyor...`;
      try {
        const res = await fetch('/upload?name=' + encodeURIComponent(file.name), {
          method: 'POST',
          body: file
        });
        if (res.ok) {
          successCount++;
        } else {
          const errText = await res.text();
          status.innerText = `Hata (${res.status}): ${errText}`;
          await new Promise(r => setTimeout(r, 4000));
        }
      } catch(e) {
        status.innerText = `Bağlantı Hatası: ${e.message}`;
        await new Promise(r => setTimeout(r, 4000));
        console.error(e);
      }
    }
    
    if (successCount > 0) {
      status.innerText = `${successCount} dosya başarıyla gönderildi!`;
    }
    document.getElementById('filePicker').value = '';
    setTimeout(() => { status.innerText = ''; }, 3000);
    loadFiles();
  });

  async function loadFiles() {
    try {
      const res = await fetch('/files');
      const files = await res.json();
      const list = document.getElementById('fileList');
      if (files.length === 0) { 
        list.innerHTML = '<div style="color:#666; text-align:center; padding: 20px 0;">İndirilenler klasörü boş</div>'; 
        return; 
      }
      
      list.innerHTML = files.map(f => `
        <div class="file-item">
          <span style="word-break: break-all; margin-right: 15px; font-size: 15px;">${f}</span>
          <a href="/download/${encodeURIComponent(f)}" download>İndir</a>
        </div>
      `).join('');
    } catch(e) {
      document.getElementById('fileList').innerHTML = '<div style="color:#ff5555; text-align:center;">Dosyalar yüklenemedi</div>';
    }
  }
  loadFiles();
  setInterval(loadFiles, 5000); // Otomatik yenile
</script>
</body>
</html>
    ''';
  }

  @override
  Widget build(BuildContext context) {
    final url = _isRunning && _ipAddress != null ? 'http://$_ipAddress:$_port' : null;

    return Container(
      color: context.theme.background,
      child: Row(
        children: [
          // Left Panel (QR & Connection Info)
          Expanded(
            flex: 4,
            child: Container(
              padding: const EdgeInsets.all(40),
              decoration: BoxDecoration(
                border: Border(right: BorderSide(color: Colors.white.withOpacity(0.05))),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [context.theme.primaryContainer, context.theme.accentPurple],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Icon(Icons.phonelink_ring_rounded, size: 40, color: Colors.white),
                  ),
                  const SizedBox(height: 24),
                  Text('Telefon Bağlantısı', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w600, color: context.theme.onSurface)),
                  const SizedBox(height: 8),
                  Text(
                    'İOS veya Android cihazınızdan PC ile hızlıca dosya alışverişi yapın.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 14, color: context.theme.onSurfaceVariant),
                  ),
                  const SizedBox(height: 48),

                  if (url != null) ...[
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: QrImageView(
                        data: url,
                        version: QrVersions.auto,
                        size: 200.0,
                        backgroundColor: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 32),
                    Text('Telefon kamerasından QR Kodu okutun', style: TextStyle(fontSize: 14, color: context.theme.onSurfaceVariant)),
                    const SizedBox(height: 8),
                    Text('veya tarayıcıya şu adresi yazın:', style: TextStyle(fontSize: 14, color: context.theme.outline)),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.05),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.white.withOpacity(0.1)),
                      ),
                      child: SelectableText(
                        url,
                        style: TextStyle(
                          fontSize: 20, 
                          fontWeight: FontWeight.w700, 
                          color: context.theme.primaryContainer,
                          letterSpacing: 1.2,
                        ),
                      ),
                    ),
                  ] else ...[
                    const CircularProgressIndicator(),
                    const SizedBox(height: 20),
                    Text(_statusMessage, textAlign: TextAlign.center, style: TextStyle(color: context.theme.accentRed)),
                    const SizedBox(height: 20),
                    ElevatedButton(
                      onPressed: _startServer,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: context.theme.primaryContainer,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                      ),
                      child: const Text('Yeniden Dene'),
                    ),
                  ]
                ],
              ),
            ),
          ),
          
          // Right Panel (Transfer Logs)
          Expanded(
            flex: 3,
            child: Container(
              color: context.theme.surfaceLow,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      border: Border(bottom: BorderSide(color: Colors.white.withOpacity(0.05))),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.swap_vert_rounded, color: context.theme.primaryContainer),
                        const SizedBox(width: 12),
                        Text('Son İşlemler', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: context.theme.onSurface)),
                      ],
                    ),
                  ),
                  Expanded(
                    child: _recentTransfers.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.history_rounded, size: 48, color: context.theme.outline.withOpacity(0.3)),
                                const SizedBox(height: 16),
                                Text('Henüz dosya transferi yapılmadı', style: TextStyle(color: context.theme.outline)),
                              ],
                            ),
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.all(16),
                            itemCount: _recentTransfers.length,
                            itemBuilder: (context, index) {
                              final log = _recentTransfers[index];
                              final isAlindi = log.contains('Alındı');
                              return Container(
                                margin: const EdgeInsets.only(bottom: 8),
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                decoration: BoxDecoration(
                                  color: context.theme.surface,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: Colors.white.withOpacity(0.05)),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      isAlindi ? Icons.download_rounded : Icons.upload_rounded,
                                      color: isAlindi ? context.theme.accentGreen : context.theme.accentBlue,
                                      size: 20,
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Text(
                                        log,
                                        style: TextStyle(color: context.theme.onSurfaceVariant, fontSize: 13),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

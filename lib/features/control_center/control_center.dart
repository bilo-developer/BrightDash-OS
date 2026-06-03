import 'dart:io';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../core/providers/system_controls_provider.dart';
import '../../core/services/wifi_service.dart';
import '../../core/services/bluetooth_service.dart';
import '../../core/services/ocr_service.dart';
import '../../core/providers/notification_provider.dart';
import '../../core/services/privilege_service.dart';

class ControlCenter extends StatefulWidget {
  final VoidCallback onClose;
  final VoidCallback? onLock;
  final VoidCallback? onOpenSettings;

  const ControlCenter({
    super.key,
    required this.onClose,
    this.onLock,
    this.onOpenSettings,
  });

  @override
  State<ControlCenter> createState() => _ControlCenterState();
}

class _ControlCenterState extends State<ControlCenter> {
  bool _wifiExpanded = false;
  bool _btExpanded = false;
  String? _connectingWifiSsid;
  String? _connectingBtMac;
  final TextEditingController _passwordCtrl = TextEditingController();

  @override
  void dispose() {
    _passwordCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // Background tap to close
        GestureDetector(
          onTap: widget.onClose,
          behavior: HitTestBehavior.opaque,
          child: Container(
            color: Colors.transparent,
            width: double.infinity,
            height: double.infinity,
          ),
        ),
        
        // Control Center Panel
        Positioned(
          top: 48,
          right: 16,
          width: 340,
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0.0, end: 1.0),
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOutCubic,
            builder: (context, value, child) {
              return Transform.translate(
                offset: Offset(0, 10 * (1 - value)),
                child: Opacity(opacity: value, child: child),
              );
            },
            child: Container(
              constraints: const BoxConstraints(maxHeight: 600),
              decoration: BoxDecoration(
                color: context.theme.surface.withOpacity(0.6),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: Colors.white.withOpacity(0.1)),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(24),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeOut,
                  width: 380,
                  decoration: BoxDecoration(
                    color: context.theme.surface.withOpacity(0.98),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: Colors.white.withOpacity(0.1),
                      width: 1,
                    ),
                  ),
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(16.0),
                    child: Consumer<SystemControlsProvider>(
                      builder: (context, provider, _) {
                        return Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            // ── Wi-Fi Toggle ──
                            _FeatureToggle(
                              icon: provider.isWifiEnabled ? Icons.wifi : Icons.wifi_off,
                              label: provider.isWifiEnabled 
                                  ? (provider.currentWifiSsid ?? 'Wi-Fi') 
                                  : 'Wi-Fi Kapalı',
                              isActive: provider.isWifiEnabled,
                              onTap: () {
                                final newStatus = !provider.isWifiEnabled;
                                provider.setWifiEnabled(newStatus);
                                context.read<NotificationProvider>().addNotification(
                                  category: 'Ağ Bağlantısı',
                                  icon: newStatus ? Icons.wifi : Icons.wifi_off,
                                  title: 'Wi-Fi',
                                  body: newStatus ? 'Wi-Fi başarıyla açıldı ve ağlar aranıyor.' : 'Wi-Fi kapatıldı.',
                                );
                              },
                              onChevronTap: () {
                                setState(() => _wifiExpanded = !_wifiExpanded);
                                if (_wifiExpanded) provider.scanWifi();
                              },
                              isExpanded: _wifiExpanded,
                            ),
                            
                            // Wi-Fi Network List
                            if (_wifiExpanded && provider.isWifiEnabled)
                              _WifiNetworkList(
                                networks: provider.wifiNetworks,
                                currentSsid: provider.currentWifiSsid,
                                connectingSsid: _connectingWifiSsid,
                                onConnect: (ssid) => _showWifiPasswordDialog(context, provider, ssid),
                                onDisconnect: () => provider.disconnectWifi(),
                                onForget: (ssid) => provider.forgetWifi(ssid),
                                onRefresh: () => provider.scanWifi(),
                              ),

                            const SizedBox(height: 12),

                            // ── Bluetooth Toggle ──
                            _FeatureToggle(
                              icon: provider.isBluetoothEnabled ? Icons.bluetooth : Icons.bluetooth_disabled,
                              label: provider.isBluetoothEnabled ? 'Bluetooth' : 'BT Kapalı',
                              isActive: provider.isBluetoothEnabled,
                              onTap: () {
                                final newStatus = !provider.isBluetoothEnabled;
                                provider.setBluetoothEnabled(newStatus);
                                context.read<NotificationProvider>().addNotification(
                                  category: 'Cihazlar',
                                  icon: newStatus ? Icons.bluetooth : Icons.bluetooth_disabled,
                                  title: 'Bluetooth',
                                  body: newStatus ? 'Bluetooth servisi başlatıldı.' : 'Bluetooth kapatıldı.',
                                );
                              },
                              onChevronTap: () {
                                setState(() => _btExpanded = !_btExpanded);
                                if (_btExpanded) provider.scanBluetooth();
                              },
                              isExpanded: _btExpanded,
                            ),

                            // Bluetooth Device List
                            if (_btExpanded && provider.isBluetoothEnabled)
                              _BluetoothDeviceList(
                                devices: provider.bluetoothDevices,
                                connectingMac: _connectingBtMac,
                                onConnect: (mac) async {
                                  setState(() => _connectingBtMac = mac);
                                  await provider.connectBluetoothDevice(mac);
                                  if (mounted) setState(() => _connectingBtMac = null);
                                },
                                onDisconnect: (mac) async {
                                  await provider.disconnectBluetoothDevice(mac);
                                },
                                onForget: (mac) async {
                                  await provider.forgetBluetoothDevice(mac);
                                },
                                onRefresh: () => provider.scanBluetooth(),
                              ),

                            const SizedBox(height: 20),
                            
                            // ── Brightness Slider ──
                            _SliderRow(
                              icon: Icons.light_mode_outlined,
                              value: provider.brightnessLevel,
                              onChanged: provider.setBrightness,
                            ),
                            
                            const SizedBox(height: 16),
                            
                            // ── Volume Slider with Mute ──
                            _SliderRow(
                              icon: provider.isMuted || provider.volumeLevel == 0 
                                  ? Icons.volume_off_outlined 
                                  : Icons.volume_up_outlined,
                              value: provider.isMuted ? 0.0 : provider.volumeLevel,
                              onChanged: provider.setVolume,
                              onIconTap: () => provider.toggleMute(),
                            ),
                            
                            const SizedBox(height: 20),
                            
                            // ── Bottom Actions ──
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                              children: [
                                _ActionButton(
                                  icon: Icons.document_scanner_outlined,
                                  label: 'OCR',
                                  onTap: () async {
                                    widget.onClose();
                                    // Small delay so control center closes before slurp starts
                                    await Future.delayed(const Duration(milliseconds: 300));
                                    final text = await OcrService.captureAndRecognize();
                                    if (text != null && text.isNotEmpty) {
                                      debugPrint('OCR captured: $text');
                                    }
                                  },
                                ),
                                _ActionButton(
                                  icon: Icons.settings_outlined,
                                  label: 'Ayarlar',
                                  onTap: () {
                                    widget.onClose();
                                    widget.onOpenSettings?.call();
                                  },
                                ),
                                _ActionButton(
                                  icon: Icons.lock_outline,
                                  label: 'Kilitle',
                                  onTap: () {
                                    widget.onClose();
                                    widget.onLock?.call();
                                  },
                                ),
                                _ActionButton(
                                  icon: Icons.restart_alt_outlined,
                                  label: 'Yeniden',
                                  onTap: () => _showPowerDialog(context, 'reboot'),
                                ),
                                _ActionButton(
                                  icon: Icons.power_settings_new_outlined,
                                  label: 'Kapat',
                                  color: context.theme.accentRed,
                                  onTap: () => _showPowerDialog(context, 'shutdown'),
                                ),
                              ],
                            )
                          ],
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  void _showWifiPasswordDialog(BuildContext context, SystemControlsProvider provider, String ssid) {
    _passwordCtrl.clear();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: context.theme.surfaceHigh,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('$ssid Ağına Bağlan', style: TextStyle(color: context.theme.onSurface, fontSize: 16)),
        content: TextField(
          controller: _passwordCtrl,
          obscureText: true,
          autofocus: true,
          style: TextStyle(color: context.theme.onSurface),
          decoration: InputDecoration(
            hintText: 'Şifre',
            hintStyle: TextStyle(color: context.theme.outline),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
            filled: true,
            fillColor: context.theme.surface,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('İptal', style: TextStyle(color: context.theme.outline)),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              setState(() => _connectingWifiSsid = ssid);
              await provider.connectWifi(ssid, _passwordCtrl.text);
              if (mounted) setState(() => _connectingWifiSsid = null);
            },
            child: Text('Bağlan', style: TextStyle(color: context.theme.primaryContainer)),
          ),
        ],
      ),
    );
  }

  void _showPowerDialog(BuildContext context, String action) {
    final isShutdown = action == 'shutdown';
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: context.theme.surfaceHigh,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          isShutdown ? 'Sistemi Kapat' : 'Yeniden Başlat',
          style: TextStyle(color: context.theme.onSurface),
        ),
        content: Text(
          isShutdown 
              ? 'Sistem kapatılacak. Emin misiniz?' 
              : 'Sistem yeniden başlatılacak. Emin misiniz?',
          style: TextStyle(color: context.theme.onSurfaceVariant),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('İptal', style: TextStyle(color: context.theme.outline)),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              widget.onClose();
              if (Platform.isLinux) {
                // Now using PrivilegeService to show UAC dialog before shutting down
                final result = await PrivilegeService.runAsRoot(
                  ['systemctl', isShutdown ? 'poweroff' : 'reboot'],
                  actionDescription: isShutdown ? 'Sistemi kapatmak için yönetici izni gerekiyor.' : 'Sistemi yeniden başlatmak için yönetici izni gerekiyor.',
                );
                if (result.exitCode != 0 && result.exitCode != 126) {
                  debugPrint('Power action failed: \${result.stderr}');
                }
              }
            },
            child: Text(
              isShutdown ? 'Kapat' : 'Yeniden Başlat',
              style: TextStyle(color: context.theme.accentRed),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Wi-Fi Network List ─────────────────────────────────────────────────────

class _WifiNetworkList extends StatelessWidget {
  final List<WifiNetwork> networks;
  final String? currentSsid;
  final String? connectingSsid;
  final void Function(String ssid) onConnect;
  final VoidCallback onDisconnect;
  final void Function(String ssid) onForget;
  final VoidCallback onRefresh;

  const _WifiNetworkList({
    required this.networks,
    required this.currentSsid,
    required this.connectingSsid,
    required this.onConnect,
    required this.onDisconnect,
    required this.onForget,
    required this.onRefresh,
  });

  void _showWifiOptionsDialog(BuildContext context, String ssid, VoidCallback onDisconnect, void Function(String) onForget) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: context.theme.surfaceHigh,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(ssid, style: TextStyle(color: context.theme.onSurface, fontSize: 16)),
        content: Text('Bu ağ ile ilgili ne yapmak istersiniz?', style: TextStyle(color: context.theme.outline, fontSize: 13)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('İptal', style: TextStyle(color: context.theme.outline)),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              onForget(ssid);
            },
            child: Text('Ağı Unut', style: TextStyle(color: context.theme.accentRed)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: context.theme.primaryContainer,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            onPressed: () {
              Navigator.pop(ctx);
              onDisconnect();
            },
            child: const Text('Bağlantıyı Kes'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedSize(
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOutCubic,
      child: Container(
        margin: const EdgeInsets.only(top: 8),
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.03),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white.withOpacity(0.05)),
        ),
        child: Column(
          children: [
            // Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Kullanılabilir Ağlar', style: TextStyle(fontSize: 11, color: context.theme.outline, fontWeight: FontWeight.w600)),
                GestureDetector(
                  onTap: onRefresh,
                  child: Icon(Icons.refresh_rounded, size: 16, color: context.theme.outline),
                ),
              ],
            ),
            const SizedBox(height: 6),
            if (networks.isEmpty)
              Padding(
                padding: const EdgeInsets.all(12),
                child: Text('Ağ taranıyor...', style: TextStyle(fontSize: 12, color: context.theme.outline)),
              )
            else
              ...networks.take(6).map((net) {
                final isConnected = net.ssid == currentSsid;
                final isConnecting = net.ssid == connectingSsid;
                return _WifiNetworkItem(
                  ssid: net.ssid,
                  signal: net.signal,
                  isSecured: net.security.isNotEmpty && net.security != '--',
                  isConnected: isConnected,
                  isConnecting: isConnecting,
                  onTap: () {
                    if (isConnecting) return;
                    if (isConnected) {
                      _showWifiOptionsDialog(context, net.ssid, onDisconnect, onForget);
                    } else {
                      onConnect(net.ssid);
                    }
                  },
                );
              }),
          ],
        ),
      ),
    );
  }
}

class _WifiNetworkItem extends StatefulWidget {
  final String ssid;
  final int signal;
  final bool isSecured;
  final bool isConnected;
  final bool isConnecting;
  final VoidCallback onTap;

  const _WifiNetworkItem({
    required this.ssid,
    required this.signal,
    required this.isSecured,
    required this.isConnected,
    required this.isConnecting,
    required this.onTap,
  });

  @override
  State<_WifiNetworkItem> createState() => _WifiNetworkItemState();
}

class _WifiNetworkItemState extends State<_WifiNetworkItem> {
  bool _hover = false;

  IconData _signalIcon() {
    if (widget.signal > 70) return Icons.wifi;
    if (widget.signal > 40) return Icons.wifi_2_bar;
    return Icons.wifi_1_bar;
  }

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 100),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          margin: const EdgeInsets.only(bottom: 2),
          decoration: BoxDecoration(
            color: widget.isConnected
                ? context.theme.primaryContainer.withOpacity(0.15)
                : _hover ? Colors.white.withOpacity(0.05) : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            children: [
              Icon(_signalIcon(), size: 16, color: widget.isConnected ? context.theme.primaryContainer : context.theme.onSurfaceVariant),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  widget.ssid,
                  style: TextStyle(
                    fontSize: 13,
                    color: widget.isConnected ? context.theme.primaryContainer : context.theme.onSurface,
                    fontWeight: widget.isConnected ? FontWeight.w600 : FontWeight.normal,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (widget.isSecured)
                Padding(
                  padding: const EdgeInsets.only(right: 4),
                  child: Icon(Icons.lock_outline, size: 12, color: context.theme.outline),
                ),
              if (widget.isConnected)
                Text('Bağlı', style: TextStyle(fontSize: 10, color: context.theme.accentGreen, fontWeight: FontWeight.w600)),
              if (widget.isConnecting)
                SizedBox(
                  width: 14, height: 14,
                  child: CircularProgressIndicator(strokeWidth: 2, color: context.theme.primaryContainer),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── Bluetooth Device List ──────────────────────────────────────────────────

class _BluetoothDeviceList extends StatelessWidget {
  final List<BluetoothDevice> devices;
  final String? connectingMac;
  final void Function(String mac) onConnect;
  final void Function(String mac) onDisconnect;
  final void Function(String mac) onForget;
  final VoidCallback onRefresh;

  const _BluetoothDeviceList({
    required this.devices,
    required this.connectingMac,
    required this.onConnect,
    required this.onDisconnect,
    required this.onForget,
    required this.onRefresh,
  });

  void _showBtOptionsDialog(BuildContext context, String mac, String name, void Function(String) onDisconnect, void Function(String) onForget) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: context.theme.surfaceHigh,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(name, style: TextStyle(color: context.theme.onSurface, fontSize: 16)),
        content: Text('Bu Bluetooth cihazı ile ilgili ne yapmak istersiniz?', style: TextStyle(color: context.theme.outline, fontSize: 13)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('İptal', style: TextStyle(color: context.theme.outline)),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              onForget(mac);
            },
            child: Text('Cihazı Unut', style: TextStyle(color: context.theme.accentRed)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: context.theme.primaryContainer,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            onPressed: () {
              Navigator.pop(ctx);
              onDisconnect(mac);
            },
            child: const Text('Bağlantıyı Kes'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedSize(
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOutCubic,
      child: Container(
        margin: const EdgeInsets.only(top: 8),
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.03),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white.withOpacity(0.05)),
        ),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Cihazlar', style: TextStyle(fontSize: 11, color: context.theme.outline, fontWeight: FontWeight.w600)),
                GestureDetector(
                  onTap: onRefresh,
                  child: Icon(Icons.refresh_rounded, size: 16, color: context.theme.outline),
                ),
              ],
            ),
            const SizedBox(height: 6),
            if (devices.isEmpty)
              Padding(
                padding: const EdgeInsets.all(12),
                child: Text('Cihaz taranıyor...', style: TextStyle(fontSize: 12, color: context.theme.outline)),
              )
            else
              ...devices.take(6).map((dev) {
                final isConnecting = dev.macAddress == connectingMac;
                return _BluetoothDeviceItem(
                  name: dev.name,
                  isConnected: dev.isConnected,
                  isConnecting: isConnecting,
                  onTap: () {
                    if (isConnecting) return;
                    if (dev.isConnected) {
                      _showBtOptionsDialog(context, dev.macAddress, dev.name, onDisconnect, onForget);
                    } else {
                      onConnect(dev.macAddress);
                    }
                  },
                );
              }),
          ],
        ),
      ),
    );
  }
}

class _BluetoothDeviceItem extends StatefulWidget {
  final String name;
  final bool isConnected;
  final bool isConnecting;
  final VoidCallback onTap;

  const _BluetoothDeviceItem({
    required this.name,
    required this.isConnected,
    required this.isConnecting,
    required this.onTap,
  });

  @override
  State<_BluetoothDeviceItem> createState() => _BluetoothDeviceItemState();
}

class _BluetoothDeviceItemState extends State<_BluetoothDeviceItem> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 100),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          margin: const EdgeInsets.only(bottom: 2),
          decoration: BoxDecoration(
            color: widget.isConnected
                ? context.theme.primaryContainer.withOpacity(0.15)
                : _hover ? Colors.white.withOpacity(0.05) : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            children: [
              Icon(
                widget.isConnected ? Icons.bluetooth_connected : Icons.bluetooth,
                size: 16,
                color: widget.isConnected ? context.theme.primaryContainer : context.theme.onSurfaceVariant,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  widget.name,
                  style: TextStyle(
                    fontSize: 13,
                    color: widget.isConnected ? context.theme.primaryContainer : context.theme.onSurface,
                    fontWeight: widget.isConnected ? FontWeight.w600 : FontWeight.normal,
                  ),
                ),
              ),
              if (widget.isConnected)
                Text('Bağlı', style: TextStyle(fontSize: 10, color: context.theme.accentGreen, fontWeight: FontWeight.w600)),
              if (widget.isConnecting)
                SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: context.theme.primaryContainer)),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── Feature Toggle ─────────────────────────────────────────────────────────

class _FeatureToggle extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isActive;
  final VoidCallback onTap;
  final VoidCallback onChevronTap;
  final bool isExpanded;

  const _FeatureToggle({
    required this.icon,
    required this.label,
    required this.isActive,
    required this.onTap,
    required this.onChevronTap,
    this.isExpanded = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 60,
      decoration: BoxDecoration(
        color: isActive 
            ? context.theme.primaryContainer 
            : Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Expanded(
            child: InkWell(
              onTap: onTap,
              borderRadius: const BorderRadius.horizontal(left: Radius.circular(16)),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(
                  children: [
                    Icon(icon, color: isActive ? Colors.white : context.theme.onSurfaceVariant, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        label,
                        style: TextStyle(
                          color: isActive ? Colors.white : context.theme.onSurfaceVariant,
                          fontWeight: FontWeight.w500,
                          fontSize: 13,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Container(width: 1, color: isActive ? Colors.black.withOpacity(0.1) : Colors.white.withOpacity(0.1)),
          InkWell(
            onTap: onChevronTap,
            borderRadius: const BorderRadius.horizontal(right: Radius.circular(16)),
            child: SizedBox(
              width: 32,
              child: Center(
                child: AnimatedRotation(
                  turns: isExpanded ? 0.25 : 0.0,
                  duration: const Duration(milliseconds: 200),
                  child: Icon(
                    Icons.chevron_right_rounded,
                    color: isActive ? Colors.white : context.theme.onSurfaceVariant,
                    size: 20,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Slider Row ─────────────────────────────────────────────────────────────

class _SliderRow extends StatelessWidget {
  final IconData icon;
  final double value;
  final ValueChanged<double> onChanged;
  final VoidCallback? onIconTap;

  const _SliderRow({
    required this.icon,
    required this.value,
    required this.onChanged,
    this.onIconTap,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        GestureDetector(
          onTap: onIconTap,
          child: MouseRegion(
            cursor: onIconTap != null ? SystemMouseCursors.click : SystemMouseCursors.basic,
            child: Icon(icon, size: 20, color: context.theme.onSurfaceVariant),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: SizedBox(
            height: 24,
            child: SliderTheme(
              data: SliderThemeData(
                trackHeight: 4,
                thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 8),
                overlayShape: const RoundSliderOverlayShape(overlayRadius: 16),
                activeTrackColor: context.theme.primaryContainer,
                inactiveTrackColor: Colors.white.withOpacity(0.1),
                thumbColor: Colors.white,
              ),
              child: Slider(
                value: value.clamp(0.0, 1.0),
                onChanged: onChanged,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ─── Action Button ──────────────────────────────────────────────────────────

class _ActionButton extends StatefulWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color? color;

  const _ActionButton({required this.icon, required this.label, required this.onTap, this.color});

  @override
  State<_ActionButton> createState() => _ActionButtonState();
}

class _ActionButtonState extends State<_ActionButton> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final iconColor = widget.color ?? context.theme.onSurfaceVariant;
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: widget.onTap,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: _hover ? iconColor.withOpacity(0.15) : Colors.transparent,
                shape: BoxShape.circle,
              ),
              child: Icon(widget.icon, size: 20, color: iconColor),
            ),
            const SizedBox(height: 4),
            Text(
              widget.label,
              style: TextStyle(fontSize: 10, color: context.theme.outline),
            ),
          ],
        ),
      ),
    );
  }
}

# BrightDash OS — Özel Linux Dağıtımı

Debian Trixie tabanlı, Flutter masaüstü kabuklu, güvenli kiosk OS.

## Gereksinimler

- Debian/Ubuntu tabanlı host (veya WSL2)
- Flutter SDK (PATH'te)
- Root yetkisi (live-build için)

## Hızlı Başlangıç

```bash
# 1. Build bağımlılıklarını kur
sudo apt install live-build squashfs-tools xorriso isolinux

# 2. ISO oluştur (Flutter build + ISO)
chmod +x build.sh
./build.sh

# 3. QEMU ile test et
qemu-system-x86_64 -m 2048 -cdrom live-image-amd64.hybrid.iso -boot d

# 4. USB'ye yaz (DİKKAT: Doğru cihazı seç!)
sudo dd if=live-image-amd64.hybrid.iso of=/dev/sdX bs=4M status=progress
```

## Dizin Yapısı

```
distro/
├── auto/config              — lb config parametreleri
├── config/
│   ├── package-lists/       — Kurulacak paketler
│   ├── hooks/live/          — Post-install scriptleri
│   └── includes.chroot/     — Sistem dosyaları
│       ├── opt/brightdash/  — Flutter build (build.sh tarafından kopyalanır)
│       ├── etc/systemd/     — Cage kiosk servisi
│       └── etc/firejail/    — Sandbox profilleri
├── build.sh                 — Ana build scripti
└── README.md                — Bu dosya
```

## Boot Akışı

```
GRUB → systemd → cage@tty1 → BrightDash Shell → Lock Screen → Desktop
```

## Güvenlik Katmanları

1. **Cage Kiosk** — Tek uygulama tam ekran, pencere yönetimi yok
2. **Firejail** — Her uygulama izole sandbox'ta çalışır
3. **PIN Lock** — 6 haneli PIN ile kilit ekranı
4. **Whitelist** — Sadece izin verilen uygulamalar çalışabilir

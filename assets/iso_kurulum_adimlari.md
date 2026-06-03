# BrightDash OS — ISO Oluşturma ve Kurulum Rehberi (v2.0)

Bu rehber, BrightDash OS'in Windows üzerinden WSL2 kullanılarak nasıl bootable bir `.iso` dosyasına dönüştürüldüğünü **adım adım**, **kanıtlanmış** ve **çalışan** yöntemlerle anlatır.

---

## 🔧 Ön Gereksinimler

| Araç | Açıklama |
|------|----------|
| **WSL2 + Debian Trixie** | `wsl --install Debian` ile kurulur |
| **Flutter SDK (WSL'de)** | `/home/admin/flutter` dizininde kurulu olmalı |
| **live-build araçları** | `sudo apt install live-build squashfs-tools xorriso isolinux grub-pc-bin grub-efi-amd64-bin` |
| **sudo NOPASSWD** | Build sırasında parola sormaması için |

### NOPASSWD Ayarı (Bir kez yapılır)
```bash
sudo visudo
# En alta ekleyin:
admin ALL=(ALL) NOPASSWD: ALL
```

---

## 📋 ISO Oluşturma Adımları (Sırasıyla)

### Adım 1: Flutter Clean ve Pub Get (Windows kilitlerini temizle)

Windows'un `build/` klasöründe oluşturduğu dosya kilitleri Linux build'i bozar. Önce bunları temizliyoruz:

```bash
# Windows PowerShell'de:
cd c:\src\project\os
flutter clean
flutter pub get
```

> **Neden?** Windows'un `.dart_tool` ve `build` klasörlerindeki dosya kilitleri, Linux'un bu dizinlere yazmasını engeller.

---

### Adım 2: Flutter Linux Build (WSL'de)

Flutter uygulamasını Linux'a özel native binary olarak derle:

```bash
# WSL Debian terminalinde:
cd /mnt/c/src/project/os
export PATH="/home/admin/flutter/bin:$PATH"
flutter build linux --release
```

**Çıktı:** `build/linux/x64/release/bundle/bright_dash` (Linux ELF binary)

> **Önemli:** Bu adım WSL'deki Flutter SDK'sını kullanmalıdır. Windows Flutter'ı Linux binary üretemez.

---

### Adım 3: Build Script'ini Çalıştır

Tüm ISO oluşturma işlemini otomatikleştiren script:

```bash
# WSL Debian terminalinde:
/bin/bash /mnt/c/src/project/os/distro/wsl_build_iso.sh
```

Bu script şu alt adımları otomatik gerçekleştirir:

#### 3a. Build dizini hazırlığı
- `distro/config/` klasörünü native Linux dosya sistemine (`/tmp/brightdash-build`) kopyalar
- Flutter build'i `config/includes.chroot/opt/brightdash/` altına kopyalar
- WSL'nin Windows dosya sistemi sınırlamalarını aşar

#### 3b. `lb config` — Live-build yapılandırması
```
lb config noauto \
    --distribution trixie \
    --binary-images iso-hybrid \
    --architectures amd64 \
    --archive-areas "main contrib non-free non-free-firmware" \
    --bootappend-live "boot=live quiet splash" \
    --debian-installer none \
    --iso-application "BrightDash OS" \
    --iso-volume "BrightDash OS v2.0"
```

#### 3c. `debootstrap` — Temel Debian sistemi oluşturma
```bash
sudo debootstrap --arch=amd64 --variant=minbase trixie chroot http://deb.debian.org/debian
```
Minimal Debian base system kurulur (yaklaşık 200 MB).

#### 3d. WSL2 /dev Workaround (KRİTİK)
WSL2'de chroot içinde `/dev/null` erişim sorunu vardır. Bu, tüm paket kurulumlarını bozar. Çözüm:

```bash
# Host /dev'i chroot'a bind-mount et
sudo mount --bind /dev chroot/dev
sudo mount --bind /dev/pts chroot/dev/pts
sudo mount -t proc proc chroot/proc
sudo mount -t sysfs sysfs chroot/sys
```

> **Bu adım atlanırsa:** `seatd`, `dbus`, `x11-common`, `cage`, `GTK`, `Firefox`, `Thunderbird` ve diğer 50+ paketin `postinst` scriptleri başarısız olur.

#### 3e. Paket kurulumu (chroot içinde)
`config/package-lists/brightdash.list.chroot` dosyasındaki tüm paketler kurulur:

| Kategori | Paketler |
|----------|----------|
| **Temel Sistem** | `linux-image-amd64`, `systemd-sysv`, `dbus`, `sudo` |
| **Ağ** | `network-manager`, `wpasupplicant` |
| **Grafik (Kiosk)** | `cage` (Wayland compositor) |
| **Flutter Bağımlılıkları** | `libgtk-3-0t64`, `libblkid1`, `libepoxy0` |
| **Uygulamalar** | `firefox-esr`, `thunderbird`, `thunar` |
| **Güvenlik** | `firejail`, `apparmor` |
| **Ses** | `pipewire`, `pipewire-pulse`, `wireplumber` |
| **Fontlar** | `fonts-dejavu-core`, `fonts-noto`, `fonts-noto-color-emoji` |

#### 3f. Sistem konfigürasyonu (Hook script'leri)
`config/hooks/live/0100-setup-brightdash.hook.chroot` çalıştırılır:

1. **`brightdash` kullanıcısı** oluşturulur (video, audio, input grupları)
2. **Cage kiosk servisi** → `graphical.target` olarak etkinleştirilir
3. **Auto-login** → tty1'de otomatik giriş yapılır
4. **Locale** → `en_US.UTF-8` ve `tr_TR.UTF-8` yapılandırılır
5. **PipeWire** → Ses sistemi etkinleştirilir
6. **NetworkManager** → Ağ servisi etkinleştirilir
7. **Veri dizinleri** → `/data/brightdash/` oluşturulur

#### 3g. SquashFS oluşturma
Tüm chroot dosya sistemi sıkıştırılır:

```bash
sudo mksquashfs chroot iso_staging/live/filesystem.squashfs \
    -comp xz -Xdict-size 100% -b 1048576
```

**Sonuç:** ~1.5 GB sistem → ~580 MB sıkıştırılmış

#### 3h. ISO imajı oluşturma
`xorriso` ile bootable ISO oluşturulur:

```bash
xorriso -as mkisofs \
    -volid "BRIGHTDASH" \
    -output BrightDashOS-v2.0.iso \
    -rational-rock -J -joliet-long \
    iso_staging/
```

---

## 🚀 Hızlı Tek Komutla Build

Tüm süreci tek seferde çalıştırmak için:

```bash
# Windows PowerShell'de önce:
cd c:\src\project\os
flutter clean; flutter pub get

# Sonra WSL Debian'da:
wsl -d Debian -- /bin/bash -c "
export PATH='/home/admin/flutter/bin:$PATH'
cd /mnt/c/src/project/os
flutter build linux --release
/bin/bash distro/wsl_build_iso.sh
"
```

Arkanıza yaslanın, **15-30 dakika** sonra `distro/BrightDashOS-v2.0.iso` hazır olacak.

---

## 💾 ISO'yu USB'ye Yazma

### Yöntem 1: Rufus (Windows)
1. `distro/rufus.exe` programını çalıştırın
2. USB sürücünüzü seçin
3. ISO dosyasını seçin: `distro/BrightDashOS-v2.0.iso`
4. **DD mode** seçin (önerilen)
5. "START" butonuna basın

### Yöntem 2: dd (Linux)
```bash
sudo dd if=distro/BrightDashOS-v2.0.iso of=/dev/sdX bs=4M status=progress
sync
```

> ⚠️ **DİKKAT:** `/dev/sdX` yerine doğru USB cihazınızı yazın! Yanlış cihaz seçimi veri kaybına neden olur.

---

## 🧪 QEMU ile Test Etme

ISO'yu gerçek donanım olmadan test etmek için:

```bash
qemu-system-x86_64 -m 2048 -cdrom distro/BrightDashOS-v2.0.iso -boot d
```

---

## 🔄 Boot Akışı

```
GRUB → Linux Kernel → systemd → cage@tty1 → BrightDash Shell → Lock Screen → Desktop
```

1. **GRUB** → Kernel ve initrd yüklenir (timeout=0, menü gösterilmez)
2. **Kernel** → Live-boot ile squashfs mount edilir
3. **systemd** → `graphical.target` başlatılır
4. **cage@tty1** → Cage Wayland compositor başlar (kiosk mode)
5. **BrightDash Shell** → `/opt/brightdash/bright_dash` tam ekran çalışır
6. **Lock Screen** → 6 haneli PIN ile kilit ekranı
7. **Desktop** → Widget'lar, başlat menüsü, görev çubuğu

---

## 🛡️ Güvenlik Katmanları

| Katman | Açıklama |
|--------|----------|
| **Cage Kiosk** | Tek uygulama tam ekran, pencere yönetimi yok |
| **Firejail** | Her uygulama izole sandbox'ta çalışır |
| **AppArmor** | Zorunlu erişim kontrolü (MAC) |
| **PIN Lock** | 6 haneli PIN ile kilit ekranı |
| **Whitelist** | Sadece izin verilen uygulamalar çalışabilir |

---

## 📁 Distro Dizin Yapısı

```
distro/
├── auto/config                          — lb config parametreleri
├── config/
│   ├── package-lists/
│   │   └── brightdash.list.chroot       — Kurulacak paketler
│   ├── hooks/live/
│   │   └── 0100-setup-brightdash.hook.chroot  — Post-install scripti
│   ├── includes.binary/boot/grub/
│   │   └── grub.cfg                     — GRUB boot yapılandırması
│   └── includes.chroot/
│       ├── opt/brightdash/              — Flutter build (otomatik kopyalanır)
│       ├── etc/systemd/system/
│       │   └── cage@.service            — Cage kiosk servisi
│       └── etc/firejail/               — Sandbox profilleri
├── wsl_build_iso.sh                     — Ana ISO build scripti (WSL2 uyumlu)
├── build.sh                             — Orijinal build scripti
├── rufus.exe                            — USB yazma aracı
└── BrightDashOS-v2.0.iso               — Oluşturulan ISO dosyası (630 MB)
```

---

## ⚠️ Bilinen Sorunlar ve Çözümleri

### WSL2 /dev/null Permission Denied
**Sorun:** `lb bootstrap` sırasında chroot içinde `/dev/null` erişilemez.
**Çözüm:** `wsl_build_iso.sh` scripti bu sorunu otomatik olarak çözer (bind mount kullanarak).

### Windows Dosya Kilitleri
**Sorun:** Flutter build dizini Windows tarafından kilitlenir.
**Çözüm:** Build öncesi `flutter clean && flutter pub get` çalıştırın.

### Flutter CRLF Hatası
**Sorun:** Windows Flutter SDK'sı WSL'de `$'\r': command not found` hatası verir.
**Çözüm:** WSL'de ayrı Flutter SDK kullanın (`/home/admin/flutter`).

---

*Son güncelleme: 20 Mayıs 2026*
*ISO Boyutu: 630 MB | Squashfs: 578 MB | 367 paket*

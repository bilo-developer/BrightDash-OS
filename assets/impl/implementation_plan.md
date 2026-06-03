# BrightDash OS — Plan A: Özel Linux Dağıtımı

**Hedef:** USB SSD'den boot eden, LUKS şifreli, Flutter masaüstü kabuklu, güvenli Linux OS.

---

## Genel Mimari

```mermaid
flowchart TD
    SSD["USB SSD (LUKS Şifreli)"] --> GRUB["GRUB2 Bootloader"]
    GRUB --> INITRAMFS["initramfs → Şifre çözme"]
    INITRAMFS --> SYSTEMD["systemd init"]
    SYSTEMD --> CAGE["Cage Wayland Compositor"]
    CAGE --> FLUTTER["BrightDash Flutter Shell"]
    
    FLUTTER --> LOCK["🔒 Lock Screen (PIN)"]
    FLUTTER --> DASH["📊 Dashboard (CPU/RAM/Disk)"]
    FLUTTER --> APPS["📱 Uygulama Başlatıcı"]
    FLUTTER --> TASKBAR["📋 Taskbar"]
    FLUTTER --> SETTINGS["⚙️ Ayarlar"]
    
    APPS --> TEL["Telegram Desktop"]
    APPS --> SIG["Signal Desktop"]
    APPS --> FF["Firefox (WhatsApp Web)"]
    APPS --> TB["Thunderbird"]
    APPS --> FM["Dosya Yöneticisi"]
    
    subgraph SANDBOX["Firejail Sandbox"]
        TEL
        SIG
        FF
        TB
    end
    
    style SSD fill:#0A0A0F,stroke:#34D399,color:#F1F1F4
    style FLUTTER fill:#0A0A0F,stroke:#4A9EFF,color:#F1F1F4
    style SANDBOX fill:#1a1a26,stroke:#EF4444,color:#F1F1F4
```

---

## USB SSD Disk Yapısı

```
/dev/sdX
├── sdX1  (512MB, FAT32, şifresiz)  → /boot/efi (GRUB + Kernel)
├── sdX2  (8GB, LUKS2 → ext4)       → /          (Root FS - İşletim sistemi)
└── sdX3  (Kalan alan, LUKS2 → ext4) → /data      (Kalıcı kullanıcı verileri)
```

| Bölüm | Boyut | Şifreleme | İçerik |
|-------|-------|-----------|--------|
| EFI | 512MB | Yok | Bootloader, kernel, initramfs |
| Root | 8GB | LUKS2 | Debian minimal + Flutter shell + uygulamalar |
| Data | Kalan | LUKS2 | Telegram oturumu, Firefox profili, notlar, ayarlar |

---

## 5 Fazlı Uygulama Planı

### Faz 1: Geliştirme Ortamı (1 hafta)

| # | İş | Detay |
|---|---|---|
| 1.1 | WSL2 veya VirtualBox'ta Debian 12 kur | Geliştirme ortamı |
| 1.2 | Flutter Linux SDK kur | `flutter config --enable-linux-desktop` |
| 1.3 | BrightDash'i Linux'a port et | `window_manager` → Linux uyumlu hale getir |
| 1.4 | `flutter build linux` ile test et | İlk çalışan Linux build |

**Kritik değişiklikler:**
- `window_manager` yerine Linux uyumlu pencere yönetimi
- `PowerShell` komutları → Linux `proc` filesystem + `sysfs`
- Windows path'leri → Linux path'leri
- Start Menu tarama → `.desktop` dosyaları + `/usr/bin`

---

### Faz 2: Flutter Shell Genişletme (2-3 hafta)

#### [NEW] Dosyalar:

| Dosya | Açıklama |
|-------|---------|
| `lib/features/lock_screen/lock_screen.dart` | PIN girişli kilit ekranı |
| `lib/core/providers/lock_screen_provider.dart` | PIN doğrulama (SHA-256) |
| `lib/features/shell/taskbar.dart` | Alt görev çubuğu |
| `lib/core/services/process_manager_service.dart` | Linux process yönetimi (`/proc`) |
| `lib/core/services/session_manager.dart` | Oturum kaydetme/yükleme |
| `lib/core/models/secure_apps_config.dart` | İzinli uygulama whitelist |
| `lib/core/services/linux_system_service.dart` | Linux sistem metrikleri (`/proc/stat`, `/proc/meminfo`) |

#### [MODIFY] Dosyalar:

| Dosya | Değişiklik |
|-------|-----------|
| `main.dart` | Shell modu, lock screen akışı, Cage entegrasyonu |
| `app_shell.dart` | Taskbar + lock screen + yeni layout |
| `system_info_service.dart` | PowerShell → `/proc` filesystem okuma |
| `windows_app_scanner.dart` → `linux_app_scanner.dart` | `.desktop` dosya tarama |
| `app_launch_service.dart` | Firejail ile sandbox'lı başlatma |
| `pubspec.yaml` | `crypto`, `dbus` paketleri ekleme |

---

### Faz 3: Özel Linux Dağıtımı (2-3 hafta)

Debian `live-build` ile minimal, özelleştirilmiş ISO oluşturma:

```bash
# Proje yapısı
brightdash-os/
├── config/
│   ├── package-lists/
│   │   └── brightdash.list.chroot    # Paket listesi
│   ├── hooks/live/
│   │   └── setup-brightdash.hook.chroot  # Kurulum scripti
│   ├── includes.chroot/
│   │   ├── opt/brightdash/           # Flutter build çıktısı
│   │   ├── etc/systemd/system/       # Auto-start servisi
│   │   └── etc/firejail/             # Sandbox profilleri
│   └── bootloaders/                  # GRUB yapılandırması
├── build.sh                          # Build scripti
└── README.md
```

**Paket listesi** (`brightdash.list.chroot`):
```
# Temel sistem
linux-image-amd64
systemd
network-manager

# Display
cage
wlr-randr

# Uygulamalar
telegram-desktop
signal-desktop
firefox-esr
thunderbird
thunar

# Güvenlik
cryptsetup
firejail

# Flutter runtime
libgtk-3-0
libblkid1
liblzma5
```

**Systemd servisi** (otomatik başlatma):
```ini
[Unit]
Description=BrightDash Desktop Shell
After=graphical.target

[Service]
Type=simple
User=brightdash
Environment=XDG_RUNTIME_DIR=/run/user/1000
ExecStart=/usr/bin/cage -- /opt/brightdash/brightdash
Restart=always

[Install]
WantedBy=graphical.target
```

---

### Faz 4: Şifreleme + Güvenlik (1-2 hafta)

| Katman | Uygulama |
|--------|---------|
| **LUKS2 Disk Şifreleme** | Boot sırasında parola ile tüm disk şifre çözme |
| **Firejail Sandbox** | Her uygulama izole namespace'de çalışır |
| **Firewall (nftables)** | Sadece HTTP/HTTPS/Telegram/Signal portları açık |
| **Dosya paylaşımı** | Samba/NFS devre dışı, USB automount kapalı |
| **AppArmor** | Ek zorunlu erişim kontrolü |

**Firejail profil örneği** (Telegram):
```
# /etc/firejail/telegram.profile
include /etc/firejail/disable-common.inc
whitelist ${HOME}/.local/share/TelegramDesktop
net none  # veya belirli portlar
no-root
caps.drop all
seccomp
private-tmp
noexec ${HOME}
```

---

### Faz 5: Bootable USB Image (1 hafta)

```bash
#!/bin/bash
# build-usb.sh - USB SSD'ye yazma scripti

DEVICE=/dev/sdX  # DİKKAT: Doğru cihazı seç!

# 1. Partition tablosu
sgdisk -Z $DEVICE
sgdisk -n 1:0:+512M -t 1:EF00 $DEVICE  # EFI
sgdisk -n 2:0:+8G   -t 2:8309 $DEVICE  # Root (LUKS)
sgdisk -n 3:0:0     -t 3:8309 $DEVICE  # Data (LUKS)

# 2. LUKS şifreleme
cryptsetup luksFormat --type luks2 ${DEVICE}2
cryptsetup luksFormat --type luks2 ${DEVICE}3
cryptsetup open ${DEVICE}2 root
cryptsetup open ${DEVICE}3 data

# 3. Format
mkfs.fat -F32 ${DEVICE}1
mkfs.ext4 /dev/mapper/root
mkfs.ext4 /dev/mapper/data

# 4. Sistemi kopyala
mount /dev/mapper/root /mnt
debootstrap bookworm /mnt
# ... Flutter shell ve uygulamaları kur
```

---

## Zaman Çizelgesi

```mermaid
gantt
    title BrightDash OS Geliştirme Takvimi
    dateFormat  YYYY-MM-DD
    section Faz 1
    WSL2/VM kurulumu           :f1a, 2026-05-19, 2d
    Flutter Linux SDK          :f1b, after f1a, 2d
    BrightDash Linux port      :f1c, after f1b, 3d
    section Faz 2
    Lock Screen                :f2a, after f1c, 4d
    Taskbar                    :f2b, after f2a, 4d
    Linux System Service       :f2c, after f1c, 3d
    Session Manager            :f2d, after f2b, 3d
    Whitelist Launcher         :f2e, after f2d, 3d
    section Faz 3
    live-build yapılandırma    :f3a, after f2e, 5d
    Paket entegrasyonu         :f3b, after f3a, 5d
    Cage + systemd             :f3c, after f3b, 4d
    section Faz 4
    LUKS şifreleme             :f4a, after f3c, 4d
    Firejail profiller         :f4b, after f4a, 3d
    Firewall + AppArmor        :f4c, after f4b, 3d
    section Faz 5
    USB image oluşturma        :f5a, after f4c, 3d
    Hardware test              :f5b, after f5a, 4d
```

**Toplam tahmini süre: ~8-10 hafta**

---

## Doğrulama Planı

| Test | Yöntem |
|------|--------|
| Flutter Linux build | `flutter build linux --release` |
| Cage kiosk modu | VM'de Cage + Flutter test |
| LUKS boot | VM'de şifreli disk boot testi |
| Firejail izolasyon | `firejail --list`, ağ izolasyon testi |
| USB SSD boot | Gerçek donanımda boot testi |
| Oturum kalıcılığı | Restart sonrası uygulama oturumlarını kontrol |
| Güvenlik taraması | `lynis audit system` ile güvenlik denetimi |

---

## Open Questions

> [!IMPORTANT]
> **Soru 1:** Geliştirme ortamı olarak WSL2 mi yoksa VirtualBox'ta tam Debian VM mi tercih edersin? (WSL2 daha hızlı ama GPU desteği sınırlı; VirtualBox tam Linux deneyimi sunar)

> [!IMPORTANT]
> **Soru 2:** WhatsApp için Firefox üzerinden WhatsApp Web kullanmak uygun mu? (WhatsApp'ın native Linux uygulaması yok, sadece web versiyonu var)

> [!IMPORTANT]
> **Soru 3:** İlk olarak Faz 1 (Flutter Linux port) ile başlamamı onaylıyor musun?

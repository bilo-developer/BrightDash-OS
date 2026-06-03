# BrightDash OS — USB Boot Rehberi

## Beklenen Boot Akışı

Eğer her şey düzgün çalışırsa, şu sırayı göreceksin:

### Adım 1: GRUB Bootloader (3 saniye)
```
┌──────────────────────────────────────────────────┐
│                                                  │
│   Debian GNU/Linux Live                          │
│   Debian GNU/Linux Live (fail-safe mode)         │
│                                                  │
│   Use ↑ and ↓ keys to select, Enter to boot     │
│                                                  │
└──────────────────────────────────────────────────┘
```
- **"Debian GNU/Linux Live"** seçili olacak, 3 saniye bekleyince otomatik boot eder
- Enter'a basarak hızlandırabilirsin

### Adım 2: Kernel Boot (5-15 saniye)
- Siyah ekranda hızlıca akan log mesajları göreceksin
- `quiet splash` parametresi sayesinde minimum mesaj olacak
- Son satırlar: `systemd`, `cage@tty1.service` gibi servisler

### Adım 3: Cage Compositor + BrightDash (5-10 saniye)
- Ekran bir anlığına siyah olacak (Cage başlatılıyor)
- Sonra **BrightDash Lock Screen** tam ekran açılacak:
  - Saat + tarih
  - PIN numpad
  - İlk açılışta varsayılan PIN: **`000000`**

### Adım 4: Desktop
- PIN girdikten sonra Dashboard + Taskbar açılacak
- Title bar OLMAYACAK (Cage kiosk modu)
- Tam ekran, pencere çerçevesi yok

---

## Olası Hatalar ve Çözümleri

### ❌ Hata 1: USB'den boot etmiyor / Windows açılıyor

**Neden:** BIOS boot sırası USB'yi görmüyor veya UEFI/Legacy uyumsuzluğu.

**Çözüm:**
1. PC'yi yeniden başlat, BIOS'a gir:
   - **KIOXIA SSD** olan sistemlerde genelde **F2** veya **DEL**
   - Bazı sistemlerde **F12** = Boot menüsü (direkt USB seçebilirsin)
2. BIOS'ta şunları kontrol et:
   - **Boot Order** → USB SSD'yi ilk sıraya koy
   - **Boot Mode** → `UEFI` olmalı (Legacy/CSM değil)
   - **Secure Boot** → Devre dışı bırak (aşağıda detay var)
3. Kaydet ve çık (F10)

---

### ❌ Hata 2: Secure Boot hatası / kırmızı uyarı ekranı

**Neden:** UEFI Secure Boot açıkken, imzasız kernel/bootloader reddediliyor.

**Ekranda göreceklerin:**
```
Secure Boot Violation
Invalid signature detected. Check Secure Boot Policy in Setup.
```

**Çözüm:**
1. BIOS'a gir
2. **Security** → **Secure Boot** → **Disabled** yap
3. Kaydet, yeniden başlat

---

### ❌ Hata 3: Siyah ekran (GRUB sonrası hiçbir şey yok)

**Neden:** GPU sürücüsü eksik veya Cage compositor çöktü.

**Çözüm:**
1. `Ctrl+Alt+F2` tuşlarına bas → TTY2 konsola geç
2. Giriş yap: kullanıcı `brightdash`, şifre `brightdash`
3. Kontrol et:
   ```bash
   # Cage servisi durumunu kontrol et
   systemctl status cage@tty1.service
   
   # Log'lara bak
   journalctl -u cage@tty1 -n 30
   
   # Flutter uygulamasını manual çalıştır
   cage -- /opt/brightdash/bright_dash
   ```
4. Eğer "no DRM device found" hatası varsa → GPU driver sorunu (Hata 5'e bak)

---

### ❌ Hata 4: Cage "failed to start" hatası

**Ekranda göreceklerin (journalctl'de):**
```
cage[xxx]: failed to start backend
wlroots: Failed to open DRM device
```

**Neden:** KMS/DRM erişimi yok veya donanım desteklenmiyor.

**Çözüm (TTY2'den):**
```bash
# Kullanıcı gruplarını kontrol et
groups brightdash
# video, render, input olmalı

# GPU'yu kontrol et
ls /dev/dri/
# card0 ve renderD128 olmalı

# Gerekirse gruba ekle
sudo usermod -aG video,render brightdash
sudo reboot
```

---

### ❌ Hata 5: GPU sürücüsü eksik

**Neden:** Nvidia/AMD/Intel GPU için doğru sürücü yok.

**Çözüm (TTY2'den):**
```bash
# GPU'nu öğren
lspci | grep -i vga

# Intel GPU için (genelde otomatik çalışır):
# Zaten dahil

# AMD GPU için:
sudo apt install firmware-amd-graphics

# Nvidia GPU için (nouveau - açık kaynak):
sudo apt install firmware-misc-nonfree
# veya Nvidia proprietary (daha iyi performans ama karmaşık)

sudo reboot
```

> [!TIP]
> Intel entegre GPU'lar genelde sorunsuz çalışır. Nvidia en sorunlu olan.

---

### ❌ Hata 6: Ağ bağlantısı yok (WiFi/Ethernet)

**Çözüm (TTY2'den):**
```bash
# NetworkManager durumunu kontrol et
systemctl status NetworkManager

# WiFi ağlarını listele
nmcli device wifi list

# WiFi'ye bağlan
nmcli device wifi connect "SSID_ADI" password "SIFRE"

# Ethernet otomatik bağlanmalı
nmcli device status
```

---

### ❌ Hata 7: Kernel Panic — "not syncing"

**Ekranda göreceklerin:**
```
Kernel panic - not syncing: VFS: Unable to mount root fs
```

**Neden:** initramfs veya live-boot düzgün yüklenmedi.

**Çözüm:**
1. GRUB menüsünde **"fail-safe mode"** seç
2. Eğer o da çalışmazsa: ISO'yu yeniden yaz (bu sefer **DD modu**'nu kullan)
3. Rufus ile tekrar yazdıktan sonra dene

---

### ❌ Hata 8: initramfs shell'e düştün

**Ekranda göreceklerin:**
```
(initramfs) _
```

**Neden:** Root filesystem bulunamadı.

**Çözüm:**
```bash
# Mevcut block cihazları listele
ls /dev/sd*
blkid

# Manuel mount dene
exit
# veya
mount /dev/sda1 /root
exit
```
Bu hata genelde ISO yazımında sorun olduğunda çıkar — ISO'yu DD modunda tekrar yaz.

---

## Kurtarma / Geri Dönüş

### Windows'a Geri Dönme
ISO boot edemezse veya sorun çıkarsa:
1. PC'yi kapat
2. USB SSD'yi çıkar
3. PC'yi aç → otomatik Windows'a dönecek

> [!IMPORTANT]
> **BrightDash OS sadece USB SSD'de çalışır, ana diskteki Windows'a DOKUNMAZ.**

### TTY Konsol Erişimi
BrightDash çöktüğünde bile Linux çalışıyor olacak:
- `Ctrl+Alt+F2` → TTY2 konsol (kullanıcı: `brightdash` / şifre: `brightdash`)
- `Ctrl+Alt+F3` → TTY3 (yedek konsol)
- `Ctrl+Alt+F1` → TTY1'e dön (Cage/BrightDash)

### Log Dosyaları
```bash
# Sistem log'ları
journalctl -b              # Bu boot'taki tüm log'lar
journalctl -u cage@tty1    # Cage servisi log'ları
dmesg | tail -30            # Kernel mesajları
```

---

## BIOS Ayarları Kontrol Listesi

Boot etmeden önce BIOS'ta şunları doğrula:

| Ayar | Olması Gereken |
|------|---------------|
| Boot Mode | **UEFI** |
| Secure Boot | **Disabled** |
| Boot Priority | **USB SSD birinci** |
| Fast Boot | **Disabled** (ilk seferde) |
| CSM/Legacy | **Disabled** |

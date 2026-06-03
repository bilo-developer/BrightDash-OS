# Faz 2: Flutter Shell Genişletme — Lock Screen, Taskbar, Güvenlik

**Hedef:** BrightDash'i basit bir dashboard'dan tam teşekküllü bir OS shell'ine dönüştürmek. PIN korumalı kilit ekranı, sistem genelinde taskbar, process yönetimi, oturum kalıcılığı ve uygulama whitelist mekanizması eklenmesi.

---

## Proposed Changes

### 2.1 Lock Screen (Kilit Ekranı)

PIN girişli, animasyonlu kilit ekranı. Uygulama başladığında veya kullanıcı kilitlediğinde gösterilir.

#### [NEW] `lib/features/lock_screen/lock_screen.dart`
- Tam ekran kilit ekranı UI
- Saat + tarih gösterimi (animasyonlu)
- 6 haneli PIN giriş alanı (numpad grid)
- Yanlış giriş shake animasyonu + hata sayacı
- 5 yanlış girişte 30sn bekleme (brute-force koruması)
- Yukarı kaydırma (swipe up) ile PIN paneline geçiş

#### [NEW] `lib/core/providers/lock_screen_provider.dart`
- PIN doğrulama mantığı (SHA-256 hash ile karşılaştırma)
- `isLocked`, `failedAttempts`, `lockoutUntil` state
- PIN değiştirme / ilk kurulum akışı
- PIN hash'i `shared_preferences`'da saklanır
- Varsayılan PIN: `000000` (ilk kurulumda değiştirme zorunlu)

#### [MODIFY] `lib/main.dart`
- Uygulama açılışında `LockScreenProvider` ekleme
- `isLocked` durumuna göre LockScreen vs AppShell gösterme

---

### 2.2 Taskbar (Alt Görev Çubuğu)

Ekranın altında sabit duran, çalışan uygulamaları ve sistem bilgilerini gösteren bar.

#### [NEW] `lib/features/shell/taskbar.dart`
- Sol: Uygulama menüsü butonu (BrightDash logo)
- Orta: Çalışan uygulama sekmeleri (isimler + ikonlar)
- Sağ: Sistem tepsisi (saat, CPU/RAM, ağ durumu, kilit butonu)
- Hover efektleri, aktif uygulama vurgusu
- Yükseklik: 48px, glassmorphism arka plan

#### [NEW] `lib/core/providers/taskbar_provider.dart`
- Çalışan uygulama listesi yönetimi
- Aktif uygulama takibi
- Sistem tepsisi bilgileri (saat, metrikler)

#### [MODIFY] `lib/features/shell/app_shell.dart`
- Alt kısma Taskbar widget ekleme
- Mevcut sidebar'ı koruyarak layout düzenleme

---

### 2.3 Process Manager Service

Linux `/proc` filesystem üzerinden process yönetimi.

#### [NEW] `lib/core/services/process_manager_service.dart`
- Çalışan process listesi (PID, isim, CPU%, RAM)
- Linux: `/proc/[pid]/stat`, `/proc/[pid]/status` okuma
- Windows: `tasklist` komutu fallback
- Process sonlandırma (`kill` / `taskkill`)
- BrightDash'in başlattığı uygulamaları PID ile takip
- Periyodik güncelleme (5sn)

#### [MODIFY] `lib/core/services/app_launch_service.dart`
- Başlatılan process'in PID'sini yakalama ve ProcessManager'a kaydetme

---

### 2.4 Session Manager (Oturum Yöneticisi)

Uygulama oturumlarını kaydedip yeniden başlatmada geri yükleme.

#### [NEW] `lib/core/services/session_manager.dart`
- Açık uygulamaları JSON olarak diske kaydetme
- Boot'ta son oturumu geri yükleme (otomatik uygulama başlatma)
- `/data/brightdash/sessions/` dizininde saklama (Linux)
- `shared_preferences` fallback (Windows geliştirme)

---

### 2.5 Secure Apps Config (Whitelist)

Hangi uygulamaların çalıştırılabileceğini kontrol eden güvenlik katmanı.

#### [NEW] `lib/core/models/secure_apps_config.dart`
- İzinli uygulama listesi (whitelist)
- JSON tabanlı konfigürasyon dosyası
- Uygulama bazında izinler: `canLaunch`, `sandboxRequired`, `networkAllowed`
- Varsayılan whitelist: Telegram, Signal, Firefox, Thunderbird, Thunar

#### [MODIFY] `lib/core/services/app_launch_service.dart`
- Başlatma öncesi whitelist kontrolü
- İzinsiz uygulama başlatma engelleme + kullanıcıya bildirim

#### [NEW] `lib/features/settings/whitelist_settings_page.dart`
- Whitelist yönetim UI (Settings altında yeni sekme)
- Uygulama ekleme/çıkarma toggle'ları
- Her uygulama için sandbox ve network izin ayarları

---

### 2.6 Değişiklik Özeti

| Dosya | İşlem | Açıklama |
|-------|-------|----------|
| `lock_screen.dart` | NEW | PIN kilit ekranı UI |
| `lock_screen_provider.dart` | NEW | PIN doğrulama + state |
| `taskbar.dart` | NEW | Alt görev çubuğu |
| `taskbar_provider.dart` | NEW | Taskbar state yönetimi |
| `process_manager_service.dart` | NEW | Process izleme + kill |
| `session_manager.dart` | NEW | Oturum kaydetme/yükleme |
| `secure_apps_config.dart` | NEW | Whitelist model |
| `whitelist_settings_page.dart` | NEW | Whitelist yönetim UI |
| `main.dart` | MODIFY | Lock screen akışı ekleme |
| `app_shell.dart` | MODIFY | Taskbar ekleme |
| `app_launch_service.dart` | MODIFY | PID takibi + whitelist |
| `pubspec.yaml` | MODIFY | `crypto` paketi ekleme |

---

## Uygulama Sırası

1. **Lock Screen** — İlk önce, çünkü diğer tüm özellikler güvenlik ardında olacak
2. **Taskbar** — OS hissiyatı için temel
3. **Process Manager** — Taskbar'ın çalışan uygulama göstermesi için gerekli
4. **Session Manager** — Process Manager'a bağımlı
5. **Secure Apps Config** — En son, diğerleri hazır olduktan sonra

---

## Open Questions

> [!IMPORTANT]
> **PIN Uzunluğu:** 6 haneli PIN yeterli mi, yoksa 4 hane mi tercih edersin?

> [!IMPORTANT]
> **Whitelist Modu:** Varsayılan olarak "sadece whitelist'tekiler çalışsın" mı, yoksa "tümü çalışsın, blacklist olanlar engellensin" mi?

> [!IMPORTANT]
> **Taskbar Konumu:** Alt kısımda sabit mi, yoksa gizlenebilir (auto-hide) olsun mu?

---

## Verification Plan

### Automated Tests
- `flutter analyze` — Statik analiz hatası olmadığını doğrulama
- `flutter build linux --release` — WSL2'de Linux build testi
- `flutter run -d windows` — Windows'ta canlı test

### Manual Verification
- Lock screen: Yanlış PIN girişi → shake animasyonu
- Lock screen: Doğru PIN → shell'e geçiş
- Taskbar: Uygulama başlatılınca taskbar'da görünmesi
- Whitelist: İzinsiz uygulama başlatma → engelleme mesajı

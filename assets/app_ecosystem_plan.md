# BrightDash OS: Uygulama Ekosistemi ve Entegrasyon Raporu

Bir işletim sistemi (veya masaüstü kabuğu) tasarlarken en kritik nokta, uygulamaların nasıl yönetileceği ve dışarıdan yeni uygulamaların sisteme nasıl entegre edileceğidir. BrightDash OS için belirlediğimiz güvenlik ve hız odaklı yapıya uygun olarak, uygulama ekosistemi 3 temel ayak üzerine inşa edilmelidir:

## 1. Sisteme Gömülü (Pre-installed) Flutter Uygulamaları
Windows 11'in Edge, Hesap Makinesi veya Ayarlar uygulaması ile birlikte gelmesi gibi, BrightDash OS de kendi temel uygulamalarıyla gelmelidir. Başka bir projede yaptığınız Flutter uygulamasını BrightDash içine almak en kolay ve en performanslı yöntemdir.

**Nasıl Yapılır? (Native Entegrasyon)**
*   **Paket (Package) Olarak Ekleme:** Geliştirdiğiniz diğer Flutter uygulamasını bir "Flutter Package" haline getirip BrightDash'in `pubspec.yaml` dosyasına yerel yol (path) olarak eklersiniz.
*   **Pencere Sistemi:** BrightDash, o uygulamayı dışarıdan bir `.exe` başlatır gibi değil; doğrudan kendi içinde, kendi hafızasında çalışan bir pencere (Widget) olarak açar.
*   **Avantajı:** Boyut çok küçük kalır, sıfır gecikme (0 ms) ile açılır ve sistemin (tema, renkler, kilit ekranı) verilerine anında erişebilir. Ayarlar, Notlar, Takvim, Dosya Yöneticisi gibi araçlar kesinlikle bu yöntemle (içe gömülü) yapılmalıdır.

## 2. Harici Uygulama Yükleme ve Kurma (App Store Mantığı)
Kullanıcıların sisteme yeni (Telegram, Spotify, VS Code gibi) uygulamalar kurabilmesi için bir paket yönetim sistemi gerekir. BrightDash güvenliğe odaklandığı için, Windows'taki gibi rastgele "ileri-ileri-kur" (.exe/.msi) mantığından ziyade **Sandbox (Yalıtılmış Alan)** mantığı kullanılmalıdır.

**Nasıl Yapılır? (Flatpak / AppImage Entegrasyonu)**
*   **Flatpak Altyapısı:** BrightDash OS altına bir "Mağaza (App Store)" arayüzü kodlarız. Bu arayüz arka planda Linux'un güvenli **Flatpak** sistemini kullanır.
*   Kullanıcı mağazadan "İndir"e bastığında, arka planda güvenli bir container indirilir.
*   İndirme bittiğinde, uygulama otomatik olarak BrightDash'in beyaz listesine (`SecureAppsConfig`) eklenir ve başlat menüsündeki "Tüm Uygulamalar" sekmesinde belirir.
*   Bu uygulamalar çalıştırıldığında (şu anki altyapıda olduğu gibi) `Firejail` veya Flatpak sandbox'ı içinde, sistem dosyalarından izole olarak başlatılır.

## 3. "Kutudan Çıkan" Hazır Sistem (Out-of-the-Box Experience)
Tıpkı Windows 11 iso dosyasını kurduğunuzda bazı şeylerin hazır gelmesi gibi, BrightDash'in de dağıtım senaryosunun (Deployment) planlanması gerekir.

**BrightDash'i Dağıtırken:**
1.  **Gömülü Araçlar:** Zaten Flutter koduna dahil ettiğimiz Notlar, Ayarlar, Saat vb. araçlar tek bir BrightDash derlemesi (executable) içinde gelecektir.
2.  **Üçüncü Parti Araçlar:** Eğer işletim sisteminizin kurulum dosyasını (ISO veya İmaj) hazırlıyorsanız, işletim sistemi imajının içine *Firefox, Telegram* gibi araçların binary'lerini önceden yüklersiniz. 
3.  BrightDash ilk kez açıldığında (İlk Kurulum Ekranı), sistemde yüklü olan bu araçları tarar ve otomatik olarak başlat menüsündeki yerlerine yerleştirir.

---

### Özet ve Sonraki Adımlar İçin Yol Haritası
Eğer elinizde halihazırda yaptığınız başka bir Flutter uygulaması varsa (Örn: bir Müzik Çalar veya Hava Durumu), onu doğrudan BrightDash'in içine bir *Modül* olarak entegre ederek başlayabiliriz. Dışarıdan kurulacak uygulamalar için ise ileride bir "BrightDash Mağaza" arayüzü tasarlayıp, arkaplanda indirme ve güvenli listeye (`SecureAppsConfig`) ekleme otomasyonu yazabiliriz.

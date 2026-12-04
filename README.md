# 💰 Aile Bütçesi (Family Budget App) — v2.0.0

Modern, hızlı ve alışkanlık kazandıran açık kaynaklı kişisel & aile bütçesi yönetim uygulaması. **Flutter**, **Riverpod**, **Firebase**, **Google ML Kit OCR** ve **Gemini Vision AI** ile geliştirilmiştir.

---

## 📥 Uygulamayı İndir (Android APK)

v2.0.0 sürümünü Android telefonunuza doğrudan kurmak için GitHub Releases sayfasından APK dosyasını indirebilirsiniz:

👉 **[v2.0.0 Sürümünü İndir (GitHub Releases)](https://github.com/GoktugFerdi/FamilyBudgetApp/releases/latest)**

> *Not: APK dosyasını indirdikten sonra Android cihazınızda "Bilinmeyen uygulamalara izin ver" seçeneğini onaylayarak kurabilirsiniz.*

---

## ✨ v2.0.0 ile Gelen Başlıca Yenilikler

### 📅 Günlük Odaklı İşlemler & Geçmiş İşlemler Arşivi
- **Temiz Günlük Akış (Bugün):** İşlemler sekmesi yalnızca bugünün kayıtlarını gösterir; ertesi gün (gece yarısı ve arka plandan dönüşte) otomatik sıfırlanarak liste birikmesini tamamen bitirir.
- **Geçmiş İşlemler (Noktalı Aylık Takvim):** Hamburger menüden veya hızlı kısayoldan ulaşılabilen arşivde, işlem yapılan günler renkli aktivite noktalarıyla işaretlenir. **Seçili Gün / Tüm Ay** geçişi ve **tüm geçmişte anlık arama** (ürün/fiş detayları dahil) ile aylar önceki harcamalar saniyeler içinde bulunur.

### 🧾 2 Katmanlı Hibrit Akıllı Fiş Tarayıcı
- **Katman 1 — Cihaz İçi Ücretsiz & Çevrimdışı OCR (ML Kit):** İnternetsiz ve sıfır maliyetle Türk market/POS fişlerinden (BİM, A101, Migros, ŞOK, CarrefourSA, kafe vb.) mağaza adı, tarih, `GENEL TOPLAM` ve ürün kalemlerini ayrıştırır.
- **Katman 2 — Gemini Vision AI (Opsiyonel):** Uygulama içinden ücretsiz Google AI Studio anahtarınızı ekleyerek buruşuk veya çok kalemli fişlerde yüksek doğruluklu yapay zekâ taraması kullanabilirsiniz.
- **Tek Toplam + Fiş Dökümü veya Kalem Kalem:** Fişinizi tek temiz işlem olarak kaydedip tüm ürün dökümünü kart detayında ve aramada saklayabilir ya da kalem kalem ayırabilirsiniz.

### 🔥 Streak (Seri), Filozof Sözleri & Akıllı Hatırlatıcı
- **Canlı Alev Animasyonlu Günlük Seri:** Haftalık 7 gün halkası, en uzun rekor ve **5 başarı rozeti** (3g, 7g, 14g, 30g, 100g).
- **"Bugün Harcama Yapmadım" (No-Spend Check-in):** Harcama yapmadığınız günlerde serinizi tek dokunuşla koruyun.
- **Aylık 2 Otomatik Seri Koruma (Freeze):** Unutulan günlerde seriniz otomatik kurtarılır.
- **Filozof Sözlü Akşam Bildirimleri:** Epiktetos, Seneca, Marcus Aurelius, Aristoteles, Konfüçyüs, Mevlânâ ve daha fazlasından her güne özel motive edici sözler (o gün giriş yapıldıysa bildirim sessizce atlanır).

### 🎨 Editoryal FinTech Arayüz & Tam Çift Dil
- **7 Özgün Editoryal Tema:** *Gece Mavisi*, *Bordo*, *Mermer Beyazı*, *Kraliyet İncisi*, *Barok Yosun*, *Okyanus Mavisi* ve *Zümrüt Yeşili* (açık/koyu mod yüksek kontrast uyumlu).
- **Canlı Hareket Dili:** İnteraktif Donut & Bar grafikleri, organik 3 katmanlı canlı ateş animasyonu, lazer fiş tarayıcı animasyonu, yönlü sekme/ekran geçişleri ve dokunsal geri bildirimler.
- **%100 Türkçe & İngilizce:** Tüm ekranlar, formlar, uyarılar ve filozof sözleri seçili dile tam uyumludur.

---

## 🧩 Temel Özellikler
- **👨‍👩‍👧‍👦 Aile Planı & Yetkilendirme:** 6 haneli davet kodu ile ortak bütçe; aile planında herkes yalnızca kendi eklediği kayıtları düzenleyip silebilir.
- **📊 İzole Finansal Özet & Grafikler:** Günlük, haftalık, aylık ve yıllık net bakiye, harcama dağılımı ve karşılaştırma grafikleri.
- **🎯 Birikim Hedefleri:** Animasyonlu ilerleme çubuğu ve hedef tamamlama takibi.
- **💳 Banka & Borç Takibi:** Taksitli borçlar ve 3 gün kala yaklaşan ödeme uyarıları.
- **🔁 Abonelik Yönetimi & Bütçe Limitleri:** Haftalık/aylık/yıllık abonelikler ve %80 / %100 harcama sınırı uyarıları.
- **📄 PDF Finansal Rapor:** Tek dokunuşla yazdırılabilir/paylaşılabilir özet rapor.

---

## 🛠️ Geliştiriciler İçin Kurulum

1. Depoyu klonlayın:
   ```bash
   git clone https://github.com/GoktugFerdi/FamilyBudgetApp.git
   cd FamilyBudgetApp
   ```
2. Bağımlılıkları yükleyin:
   ```bash
   flutter pub get
   ```
3. Firebase yapılandırmasını ekleyin:
   - `android/app/google-services.json.example` dosyasını `android/app/google-services.json` olarak kopyalayıp kendi Firebase proje bilgilerinizi girin.
4. *(Opsiyonel)* Katman 2 Gemini AI Fiş Tarayıcı için proje kökünde `.env` dosyası oluşturun:
   ```env
   GEMINI_API_KEY=your_google_ai_studio_key
   ```
5. Uygulamayı çalıştırın:
   ```bash
   # Standart çalıştırma (Katman 1 Offline OCR her zaman aktiftir)
   flutter run

   # .env içindeki Gemini AI anahtarı ile çalıştırma
   flutter run --dart-define-from-file=.env
   ```
6. Testleri doğrulayın:
   ```bash
   flutter test
   ```

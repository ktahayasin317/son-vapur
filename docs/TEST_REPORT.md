# Son Vapur — Test ve Doğrulama Raporu

**Tarih:** 18 Aralık 2026  
**Godot:** 4.7.2.stable.official.ed1daf0bf  
**Proje:** `son_vapur` (Bosphorus Atlas: Son Vapur v1.0)  
**Test betiği:** `tests/test_runner.gd` · **Sahne:** `tests/test_runner.tscn`

## 1. Otomatik test sonucu

| Ölçüt | Sonuç |
|---|---|
| Toplam kontrol | **88** |
| Geçen | **88** |
| Başarısız | **0** |
| Çıkış kodu | 0 |

Komut:

```powershell
& 'godot.exe' `
  --headless --path 'son_vapur' --log-file 'son_vapur\docs\test.log' res://tests/test_runner.tscn
```

Ham çıktı: `docs/test.log` (`TEST_SUMMARY passed=88 failed=0`).

> Not: Godot başsız test sahnesi kapanırken bazı ses/görsel kaynakları için “resources still in use at exit” uyarıları basar; bunlar test sonlandırma sırasındaki kaynak temizliği uyarılarıdır, oynanış hatası değildir ve çıkış kodu 0'dır. Oyun içi hata günlükleri boştur.

## 2. Kapsam

### 2.1 Hikâye verisi (8 kontrol)
- 5 bölüm, 4 giriş sayfası, 3 final.
- Her bölümde en az 4 replik, tam 2 seçim, başlık ve hatıra eşyası.
- Her seçimde etiket, cümle, konuşmacı ve karşılık metni.
- Final kuralları: `kaptan`, `sabah`, `sessiz`.
- Eminönü iskele koordinatının 1800 px plan çerçevesinde olması.

### 2.2 Harita, su ve seyir (15 kontrol)
- Su maskesi (1024 px) ve plan dokusunun (1800 px) yüklenmesi.
- `AStarGrid2D` başlatılması.
- Başlangıç noktası, 5 iskele ve serbest su hedefinin yeterli açıklıkta su olması.
- Başlangıç noktasının ilk iskeleye etkileşim yarıçapında olması.
- Zincirleme su yolu: `başlangıç → I → II → III → IV → V`.
- Serbest suya otomatik rota oluşturulması.
- **Gerçek seyir simülasyonu:** Eminönü'nden Galata'ya 70 karede (60 Hz) karaya oturmadan varış ve iskeleye oturma.

### 2.3 Oyun durumu, kayıt/yükleme (9 kontrol)
- Yeni oyunun ilerlemeyi, seçimleri, ayar sonuçlarını ve kaydı sıfırlaması.
- Bölüm kaydı sonrası ilerleme, şiirsel not ve tam ayar sayaçları.
- Kayıt dosyasının yazılması, yüklenmesi, sonraki bölümlerin temizlenmesi.
- Gemi konumunun ve mevcut bölümün geri yüklenmesi.

### 2.4 Arayüz ve girdi (10+ kontrol)
- Giriş sonrası oynanış ekranına geçiş.
- Hatıra Defteri, mola, yardım ekranlarının açılması/kapanması.
- Yardım ekranından molaya geri dönüş.
- Ses aç/kapat anahtarı.
- Girdi kilidinin dümen üzerindeki etkisi.
- Reddedilen kara tıklamasında geri bildirim bildirimi.

### 2.5 Üç finalin baştan sona oynanması (3 × 15 kontrol)
Her final için başlıktan başlayıp giriş, dört normal bölüm, Kız Kulesi, ayar, son karar, Nuri'nin karşılığı ve final ekranı çalıştırıldı:

| Seçimler (I–IV) | Son karar | Beklenen final | Sonuç |
|---|---|---|---|
| Şiirsel, Şiirsel, Şiirsel, Şiirsel | Işığı yak | **Yeni Kaptan** | Geçti |
| Şiirsel, Şiirsel, Şiirsel, Şiirsel | Işığı söndür | **Sabaha Karşı** | Geçti |
| Sade, Şiirsel, Sade, Şiirsel | Işığı söndür | **Sessiz Rıhtım** | Geçti |

Her oynanışta doğrulananlar: 5 hatıra, 4 normal bölüm sonrası ilerleme, final ayarı, son seçim, final ekranı, istatistikler, kaydın temizlenmesi, başlığa dönüş.

### 2.6 Devam Et akışı (9 kontrol)
- İlk fener sonrası otomatik kayıt.
- Başlıkta “Devam Et”in etkinleşmesi.
- Kayıtlı bölüm başlığının HUD'a gelmesi.
- Gemi konumunun geri yüklenmesi.
- Geri yüklenen oyundan II. bölümün başlatılabilmesi.

## 3. Manuel doğrulamalar

### 3.1 Görsel oynanış testi (Godot MCP köprüsü)
Canlı oyun çalıştırılarak aşağıdaki ekranlar tek tek açıldı, görselleri incelendi ve `docs/screens/` altına kaydedildi:

| Dosya | Ekran |
|---|---|
| `01_title.png` | Başlık ekranı |
| `02_intro.png` | Giriş sayfası |
| `03_game_play.png` | Ana oynanış: harita + HUD + iskele istemi |
| `04_story.png` | Hikâye kartı |
| `05_choice.png` | Defter notu seçimi |
| `06_tune.png` | Fener Ayarı |
| `07_tune_locked.png` | Tam ayar sonucu |
| `08_after_first.png` | İlk fener sonrası ilerleme |
| `09_journal.png` | Hatıra Defteri |
| `10_help.png` | Nasıl Oynanır? |
| `11_pause.png` | Mola menüsü |
| `12_final_choice.png` | Kız Kulesi son kararı |
| `13_ending_sabah.png` | Sabaha Karşı finali |
| `00_presentation.jpg` | 6 ekrandan oluşan sunum sayfası |

Görsel inceleme sırasında bulunan ve düzeltilen sorunlar:
- Yardım ekranındaki kontrol satırlarının çakışması → satır aralığı 64 px'e çıkarıldı.
- Final ekranındaki paragraf çakışması → paragraflar otomatik yükseklikli `VBoxContainer` içine alındı, yazı boyutu ve dikey ritim yeniden ayarlandı.
- Başlangıçta “Galata” etiketinin iskele istemiyle örtülmesi → etiket kaydırıldı.
- Ana ekranın alt kısmında içerik taşması → HUD dikey yerleşimi esnek boşlukla düzenlendi.

### 3.2 Export doğrulaması
- `build/SonVapur.exe` — 128.760.912 bayt (~123 MiB), tek dosyalık Windows release.
- Export günlüğü: `docs/export.log` (`[ DONE ] savepack`).
- Exe çalıştırıldı; `SonVapur` süreci yanıt verdi, pencere başlığı **“Son Vapur — Bosphorus Atlas”** olarak görüldü.
- Export'a testler, araçlar ve dokümanlar dahil edilmedi (`exclude_filter="tests/*, tools/*, docs/*"`).
- Masaüstü kopyası: `Son Vapur\SonVapur.exe` + kısayol.

### 3.3 Proje tanılaması
- Godot `get_project_diagnostics`: 6 betik / 8 dosya, **0 hata**, **0 tanılama**.
- Tüm GDScript dosyaları derleme ve çalışma zamanı testlerinden geçti.
- GDScript uyarıları (gölgeleme, kullanılmayan değişken) giderildi.
- Motorun GL Compatibility altında 2D MSAA desteği olmadığına dair uyarıyı önlemek için `msaa_2d` ayarı kaldırıldı.

## 4. Bilinen sınırlamalar

- Oyun Türkçe ve tek oyunculudur; seslendirme yoktur, metin tabanlıdır.
- Müzik ve efektler özgün sentezdir; profesyonel stüdyo kaydı değildir.
- Harita sanatsal amaçla stilize edilmiş bir kartografik makettir; birebir navigasyon/ölçüm aracı değildir.
- Windows dışı platformlar için export yapılmamıştır; proje taşınabilir Godot projesi olarak Linux/macOS'ta da açılabilir.
- Ekran düzeni 1440×900 tasarımına göredir; farklı oranlarda mektup kutusu kullanılır.

# SON VAPUR  
### Boğaz'da Bir Hatıra Yolculuğu

> **Godot 4.7.2** ile geliştirilmiş, İstanbul'da geçen, tek oyunculu, Türkçe, hikâye odaklı bir anlatı keşif oyunu.  
> Önceki **Bosphorus Atlas** kabartma haritasının evrenine kurulmuş, özgün müzik ve seslerle tamamlanmış bağımsız bir oyun.

**[⬇ Windows için indir](https://github.com/ktahayasin317/son-vapur/releases/latest/download/SonVapur-Windows.zip)** (54 MB, ZIP) · [Tüm sürümler](https://github.com/ktahayasin317/son-vapur/releases)

![Son Vapur oyun sunumu](docs/screens/00_presentation.jpg)

---

## 1. Oyun nedir?

**31 Aralık, gün batımı.** Şehir yılın son akşamını yaşarken Eminönü rıhtımında eski bir zarf seni bekliyor. İçinde 00 numaralı bir bilet ve deden **Kaptan Nuri**'nin el yazısı var:

> “Deniz, son seferimi tamamlayamadım. Poyraz'ı al; beş iskelede bıraktığım ışıkları topla.”

Sen **Deniz**'sin. Boğaz'ın en sessiz vapuru **Poyraz**'ın dümenine geçiyor, canlı bir İstanbul haritası üzerinde beş iskeleye yanaşıyorsun:

1. **Eminönü — Simitçi Tezgâhı** · *Susam ve Martı* · tema: paylaşmak
2. **Galata — Durmadan İşleyen Saat** · *Vapur Düdüğüyle Kurulan Saat* · tema: zaman
3. **Ortaköy — Köprüdeki Keman** · *Köprüyü Ayakta Tutan Ses* · tema: köprü kurmak
4. **Üsküdar — Rıhtımda Bekleyen Fener** · *Sabaha Kadar Yanan Cam* · tema: beklemek
5. **Kız Kulesi — Son İskele** · *Sabaha Kalan Işık* · tema: devretmek

Her iskelede bir hatıra dinliyor, hatıra defterine iki farklı cümleden birini yazıyor ve feneri **Fener Ayarı** ritüeliyle yakıyorsun. Beşinci fenerde Poyraz'ın geleceğine karar veriyorsun. İlk dört bölümdeki notların ve son kararın **üç farklı finalden** birini açar.

Bu bir yarış ya da savaş oyunu değil; **yavaş, atmosferik, okumaya ve keşfe dayalı bir yolculuk**. Tek oturuşta 10–20 dakikada tamamlanabilir; ancak farklı notlar ve finaller için yeniden oynanabilir.

---

## 2. Hemen oynamak

### Masaüstünden

- Masaüstündeki **Son Vapur** kısayoluna çift tıkla.
- Oyun dosyası: `Son Vapur\SonVapur.exe`
- Tek dosyalık Windows release build'idir (PCK gömülü, yaklaşık 123 MiB). Kurulum veya internet bağlantısı gerektirmez.

### Projeden

1. Godot **4.7.2**'yi aç.
2. `son_vapur/project.godot` dosyasını içe aktar.
3. **F5** ile çalıştır. Ana sahne: `main.tscn`.

> Proje klasörünü Godot 4.7.2 ile açtıktan sonra gerekli tüm import işlemleri otomatik yapılır. Ek eklenti veya MCP bağlantısı gerekmez.

### Komut satırından

```powershell
# Projeyi çalıştır
& 'godot.exe' --path 'son_vapur'

# Testler (88 kontrol)
& 'godot.exe' `
  --headless --path 'son_vapur' res://tests/test_runner.tscn

# Windows release export
& 'godot.exe' `
  --headless --path 'son_vapur' --export-release 'Windows Desktop' 'son_vapur\build\SonVapur.exe'
```

---

## 3. Kontroller

| Girdi | İşlev |
|---|---|
| **W A S D / Yön tuşları** | Poyraz'ın dümeni: su üzerinde serbest hareket |
| **Sol tık (suya)** | Suya tıkladığın noktaya A* rota çizer ve Poyraz'ı otomatik seyrettirir |
| **Sol tık (parlayan fener / etiketi / iskele)** | Poyraz'ı sıradaki iskeleye otomatik yanaştırır |
| **E / Boşluk / Enter** | İskeleye yanaş, diyalog kutusunu ilerlet, fener ayarını kilitle |
| **1 – 2 / A – D / B** | Defter notunu veya son kararı seç |
| **Tab / J** | Hatıra Defteri'ni aç / kapat |
| **Esc** | Duraklat / overlay kapat |
| **M** | Sesi aç / kapat |
| **Fare** | Tüm düğmeler ve seçim kartları |

Fareyle de tamamen oynanabilir: parlayan fenere tıkla → Poyraz otomatik yanaşır → diyalog kutusunda **Devam**'a tıkla → seçim kartına tıkla → **Ayarı Kilitle**'ye tıkla. Dilediğin zaman dümeni klavyeyle devralabilirsin.

---

## 4. Oynanış akışı

```text
Başlık ekranı
   │  Yolculuğa Başla
   ▼
4 sayfalık giriş (Kaptan Nuri'nin notu)
   ▼
Canlı Boğaz haritası ──► iskeleye yanaş ──► hikâye kartı (4 replik)
   ▲                                              │
   │                                       2 nottan birini seç
   │                                              │
   │                                      kısa karşılık repliği
   │                                              │
   │                                     Fener Ayarı (ibre ritmi)
   │                                              │
   └──────────── otomatik kayıt ◄──── ışık yandı, sonraki fener
                                                  │
                                       beşinci fener: son karar
                                                  ▼
                                      3 finalden biri + istatistikler
```

### Harita ve Poyraz

- Harita, **Bosphorus Atlas** 12,8 × 12,8 km planıdır: Boğaz, Haliç, Marmara, 125 binden fazla bina, yollar, parklar ve beş fener işareti.
- Su üzerinde serbest hareket gerçek bir **su maskesi**yle denetlenir; Poyraz karaya oturmaz, sığlıkta yumuşak bir uyarı alır.
- **AStarGrid2D** ile hedefe giden su yolu hesaplanır; haritadaki altın noktalı çizgi sıradaki iskeleye güncel rotayı gösterir.
- Fareyle suya tıklamak hedefe rota çizer; fenere tıklamak doğrudan otomatik yanaşmayı başlatır. Klavye dümeni otomatik seyri anında iptal eder.
- Poyraz'ın arkasında dümen suyu, güvertesinde sıcak bir fener ışığı, haritada ise yavaşça süzülen toz zerreleri ve su üzerinde canlı parıltılar vardır.

### Fener Ayarı

Her fenerde ibre kemer üzerinde sağa sola sallanır ve her dönüşte biraz hızlanır. İbre **altın bölge**deyken **Boşluk / Enter**'a bas veya **Ayarı Kilitle**'ye tıkla:

- **Tam ayar** → fener berrak yanar; finalde “Usta Fenerci” unvanı için beşini de tutmalısın.
- **Kısık ayar** → ilerlemeyi asla engellemez; fener yine de yolunu bulur, sadece daha yumuşak yanar.

### Hatıra Defteri ve otomatik kayıt

- **Tab** ile açılan defterde tamamlanan bölümlerin eşyası, seçtiğin cümle, tema ve ayar kalitesi görünür; henüz gidilmeyen fenerler “Henüz yazılmadı” olarak durur.
- Her fener yandığında ilerleme `user://son_vapur_save.json` dosyasına **otomatik kaydedilir**.
- Başlıktaki **Devam Et** düğmesi seni kaldığın fenerden ve Poyraz'ın son konumundan başlatır.
- Finale ulaştığında kayıt temizlenir; yeni bir yolculuk baştan başlar.

---

## 5. Finaller (spoiler)

Son fenerde **Poyraz'ın fenerini ne yapacağına** karar verirsin:

| Son karar | Koşul | Final | Ton |
|---|---|---|---|
| **A · Işığı yak** | — | **Yeni Kaptan** | Poyraz yola devam eder; Deniz yeni kaptandır. |
| **B · Işığı söndür** | İlk dört bölümde dört *şiirsel not* da seçilmişse | **Sabaha Karşı** | En aydınlık son: ışık söner, hatıralar şehirde yaşar. |
| **B · Işığı söndür** | Şiirsel notlardan en az biri eksikse | **Sessiz Rıhtım** | Sakin, buruk ama sıcak bir veda. |

Her final, yolculuk istatistiklerinle birlikte ayrı bir arka plan ve kendi kapanış cümlesiyle sunulur:  
`HATIRALAR 5/5 · ŞİİRSEL NOT x/4 · TAM AYAR x/5` ve beş tam ayarda `USTA FENERCİ`.

---

## 6. Özellikler

- **Özgün hikâye ve karakterler:** Deniz, Kaptan Nuri, Hasan Amca, Saatçi Roza, Kemancı Aram, Meryem ve Poyraz.
- **5 bölüm, 20+ diyalog repliği, 10 defter notu, 4 giriş sayfası, 3 final** — tamamı Türkçe.
- **Canlı kartografik harita:** Bosphorus Atlas planı, animasyonlu su parıltıları, altın kıyı çizgisi hissi, fener işaretleri, güncel A* rota çizgisi, iskele halkaları.
- **Serbest gemi kullanımı:** su maskeli çarpışma, ivme/sürtünme, yumuşak dönüş, dümen suyu, otomatik seyir.
- **Özgün ambiyans müziği:** 64 saniyelik kesintisiz döngü *Bosphorus Nocturne* (ney benzeri melodiler, kanun/ud tınılı arpejler, yastık akorlar, alçak çerçeve davulu, su yatağı, uzak vapur düdükleri) ve 36 saniyelik final parçası *Sabaha Karşı*.
- **16 sentezlenmiş ses efekti:** vapur düdüğü, çan, martı, fener tutuşması, su sıçraması, ayar başarı/ıska sesleri, arayüz tıkları, kâğıt hışırtısı.
- **Arayüz:** başlık ekranı, 4 sayfalık sinematik giriş, ana HUD, hikâye/karakter kartları, seçim kartları, fener ayarı, hatıra defteri, yardım rehberi, mola menüsü, final ekranları.
- **Otomatik kayıt / devam etme**, ses açma-kapama, tamamen fareyle oynanabilirlik.
- **Dışa aktarılmış tek dosyalık Windows çalıştırılabilir dosyası** ve MCP köprüsüyle doğrulanmış oynanış.

---

## 7. Teknik yapı

| Katman | Ayrıntı |
|---|---|
| Motor | Godot **4.7.2.stable.official** |
| Dil | GDScript (8 betik, sınıf tabanlı) |
| Renderer | GL Compatibility (geniş uyumluluk; RTX 4050'de OpenGL 3.3) |
| Tasarım alanı | 1440 × 900, `canvas_items` esnetme, `keep` oranı; 16:10 ve benzeri pencerelerde mektup kutusu |
| Görsel katmanlar | `Control` tabanlı arayüz + özel `_draw()` harita katmanı + 3 canvas shader |
| Shader'lar | `map_water.gdshader` (su parıltısı, film greni, vinyet), `title_overlay.gdshader` (sinematik lacivert perde), `bg_soft.gdshader` (radyal stüdyo arka planı) |
| Harita verisi | 1800 px plan (`map_plan.png`), 1024 px su maskesi (`water_mask.png`) |
| Ses | 44,1 kHz 16-bit stereo WAV; 2 müzik parçası + 16 efekt |
| Kayıt | `user://son_vapur_save.json` (JSON, sürüm 1) |

### Proje ağacı

```text
son_vapur/
├── project.godot                Godot proje ayarları
├── main.tscn                    Ana sahne (tek kök Control + main.gd)
├── export_presets.cfg           Windows Desktop export preset'i
├── build/
│   └── SonVapur.exe             Tek dosyalık Windows release build'i
├── scripts/
│   ├── main.gd                  Başlık, HUD, giriş, hikâye, ayar, overlay, final, ses
│   ├── map_board.gd             Harita çizimi, Poyraz, su maskesi, A*, otomatik seyir
│   ├── story_data.gd            Tüm bölümler, giriş sayfaları, finaller, tuşlar
│   ├── game_state.gd            Autoload: ilerleme, seçimler, kayıt/yükleme
│   ├── lantern_gauge.gd         Fener Ayarı ritim aracı
│   └── ui_factory.gd            Renkler, tipografi, stil kutuları, düğmeler
├── shaders/                     3 canvas shader
├── assets/
│   ├── fonts/                   8 OFL font + lisans metinleri
│   ├── images/                  title, plan, historic, strait, night, mask, icon
│   └── audio/                   18 WAV dosyası (2 müzik + 16 SFX)
├── tests/
│   ├── test_runner.gd           88 kontrollük başsız test paketi
│   └── test_runner.tscn
├── tools/
│   ├── make_game_assets.py      Atlas renderlarından oyun görselleri + su maskesi
│   ├── make_audio.py            Özgün müzik ve efekt sentezi
│   ├── make_game_sheet.py       Sunum sayfası
│   └── check_docks.py           İskele konumu doğrulama
├── docs/
│   ├── .gdignore                Dokümanların Godot tarafından import edilmesini engeller
│   ├── screens/                 13 oynanış ekran görüntüsü + sunum sayfası
│   ├── test.log                 Son test çalıştırmasının ham çıktısı
│   ├── export.log               Release export günlüğü
│   └── TEST_REPORT.md           Test ve doğrulama raporu
└── README.md                    bu dosya
```

### Görsel varlıkların kaynağı

- `title_bg.jpg`, `historic.jpg`, `strait.jpg`, `night.jpg`, `map_plan.png`: önceki **Bosphorus Atlas** Blender projesinin final renderlarından oyun için yeniden boyutlandırılmış/optimize edilmiş sürümler. Harita verisi © OpenStreetMap katkıcıları, **ODbL 1.0**.
- `water_mask.png`: Bosphorus Atlas arazi/deniz poligonlarından 1800 px plan kamerasıyla birebir hizalanacak şekilde üretilmiş 1024 px su maskesi.
- `icon.png`: bu oyun için çizilmiş özgün hilal + vapur amblemi.
- Fontlar: **Marcellus**, **Barlow**, **Crimson Text** — SIL Open Font License 1.1; lisans metinleri `assets/fonts/OFL-*.txt` içinde.

### Ses varlıklarının kaynağı

Tüm müzik ve efektler `tools/make_audio.py` tarafından sıfırdan sentezlenmiştir; hiçbir üçüncü taraf örnek/müzik kullanılmamıştır. Bu nedenle sesler bu projeyle birlikte özgün olarak dağıtılabilir:

- `bosphorus_nocturne.wav` — 64,0 sn, 11,3 MB; D minör / Hicaz renkli döngü.
- `sabaha_karsi_finale.wav` — 36,0 sn, 6,4 MB; F–C–Dm–Bb ilerleyişiyle final teması.
- 16 efekt: `ui_click`, `ui_hover`, `ui_back`, `choose`, `arrive`, `water_hit`, `gull`, `gull_far`, `bell`, `horn`, `lantern`, `tune_hit`, `tune_miss`, `success`, `paper`, `deny`.

---

## 8. Testler ve doğrulama

```powershell
& 'godot.exe' `
  --headless --path 'son_vapur' --log-file 'son_vapur\docs\test.log' res://tests/test_runner.tscn
```

**Sonuç: 88 / 88 kontrol geçti, 0 başarısız.** Ayrıntılar için [docs/TEST_REPORT.md](docs/TEST_REPORT.md).

Kapsanan başlıca alanlar:

- Hikâye verisi bütünlüğü: 5 bölüm, 4 giriş sayfası, 3 final, her bölümde 4+ replik ve 2 seçim.
- Final kuralları: `kaptan`, `sabah`, `sessiz` koşulları.
- Harita ve su maskesi: 5 iskele + başlangıç noktası için yeterli su açıklığı, A* zinciri (`başlangıç → I → II → III → IV → V`).
- Gerçek otomatik seyir simülasyonu: Eminönü'nden Galata'ya 70 simüle karede karaya oturmadan varış ve iskeleye oturma.
- Kayıt/yükleme: ilerleme, seçimler, ayar sonuçları, gemi konumu; Devam Et akışı.
- Üç finalin baştan sona oynanması (tüm bölümler, seçimler, ayarlar, final ekranı, istatistikler, kayıt temizliği).
- Arayüz: defter, mola, yardım, sese aç/kapat, overlay geri dönüşleri, girdi kilidi.
- Varlıklar: plan boyutu, maske boyutu, iki müzik parçasının yüklenmesi ve süreleri.

Ek manuel doğrulamalar:

- Godot MCP köprüsüyle canlı oyun çalıştırıldı; başlık, giriş, oynanış, hikâye, seçim, fener ayarı, defter, yardım, mola, son karar ve final ekranları görsel olarak incelendi.
- Oyun `docs/screens/` altındaki 13 ekran görüntüsüyle belgelendi.
- `build/SonVapur.exe` çalıştırıldı; süreç yanıt verdi ve pencere başlığı **“Son Vapur — Bosphorus Atlas”** olarak doğrulandı.

---

## 9. Sorun giderme

- **Pencere açılmıyor / ekran kartı uyarısı:** Proje GL Compatibility kullanır; güncel ekran kartı sürücüsüyle OpenGL 3.3 yeterlidir. Godot'u `--rendering-driver opengl3` ile başlatabilirsin.
- **Devam Et pasif:** Henüz bir fener yakılmadığı için kayıt yoktur. İlk feneri tamamladığında otomatik kayıt oluşur.
- **Ses gelmiyor:** `M` tuşuyla veya Duraklat → Ses düğmesiyle açık olduğundan emin ol. Sistem sesini kontrol et.
- **Kayıt dosyasını sıfırlamak:** `%APPDATA%\Godot\app_userdata\Son Vapur — Bosphorus Atlas\son_vapur_save.json` dosyasını sil ya da başlıktan **Yolculuğa Başla**'yı seç.
- **Windows SmartScreen uyarısı:** İmzasız bağımsız build'lerde olağan bir durumdur; “Daha fazla bilgi → Yine de çalıştır” seçilebilir.
- **Yeniden export:** `export_presets.cfg` içindeki `Windows Desktop` preset'i kullanılır; Godot 4.7.2 export şablonları kurulu olmalıdır.

---

## 10. Lisanslar ve atıflar

- **Harita verisi:** © OpenStreetMap katkıcıları, Open Database License (ODbL) 1.0.  
  Kaynaklar: BBBike Istanbul OSM extract ve OpenStreetMap Data land polygons. Ayrıntılar önceki `bosphorus_atlas/README.md` içindedir.
- **Atlas renderları ve türetilmiş oyun görselleri:** Bosphorus Atlas projesinin özgün sanat yönetimi; OSM türevleri ODbL 1.0 kapsamındadır.
- **Kitap/kapak/oyun içi tipografi:** Marcellus, Barlow, Crimson Text — SIL OFL 1.1 (`assets/fonts/OFL-*.txt`).
- **Hikâye, kod, arayüz tasarımı, ikon, shader'lar, müzik ve sesler:** Bu proje için özgün olarak üretilmiştir.
- **Godot Engine:** MIT lisansı; © Godot Engine katkıcıları.

---

> **“Işığı söndürmek, onu unutmak değildir.”**  
> — Kaptan Nuri, *Son Vapur*

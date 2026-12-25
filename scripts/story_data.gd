class_name StoryData
extends RefCounted

## All narrative content, map coordinates and ending rules for Son Vapur.
## Coordinates are in the 1800 px Bosphorus Atlas plan frame so the map,
## beacons, docks and water mask share one exact coordinate system.

const GAME_TITLE := "SON VAPUR"
const GAME_SUBTITLE := "Boğaz'da Bir Hatıra Yolculuğu"
const VERSION := "1.0"

const START_PX := [739.7, 1055.5]
const INTERACT_RADIUS_PX := 34.0
const ROMAN := ["I", "II", "III", "IV", "V"]

const STOPS := [
	{
		"id": "eminonu",
		"chapter": "I",
		"place": "EMİNÖNÜ",
		"subtitle": "Simitçi Tezgâhı",
		"title": "Susam ve Martı",
		"theme": "Paylaşmak",
		"voice": "Hasan Amca",
		"beacon_px": [720.6, 1086.6],
		"dock_px": [732.6, 1067.4],
		"label_offset": [-82.0, 24.0],
		"accent": "#e4b25e",
		"item": "Susam Kokulu Bilet",
		"item_desc": "Cebinde hâlâ sıcak. Üzerindeki numara: 00.",
		"hook": "Eminönü'nde her sabah aynı tezgâh kurulur. Yarım simit, bir avuç martı ve bir adamın kırk yıllık selamı.",
		"lines": [
			{"who": "Kaptan Nuri'nin Defteri", "text": "31 Aralık. Eminönü. Deniz, ilk fenerini ararken önce en küçük şeye bak: bir simidin sıcaklığına."},
			{"who": "Hasan Amca — Simitçi", "text": "Kırk yıl bu rıhtımda simit sattım. Kışın vapur gecikince ceplerine sıcak simit koyardım. Kimse 'borcum kaldı' demedi; ben de kimseye sormadım."},
			{"who": "Hasan Amca — Simitçi", "text": "Martılar da müşterimdi. Bir simidi ikiye bölerdim: yarısı bana, yarısı kanatlarına. Şimdi bak, hâlâ peşimden geliyorlar."},
			{"who": "Kaptan Nuri'nin Defteri", "text": "Paylaşmak, bir şehri ayakta tutan en sessiz iskeledir. Bugünün sorusu: Bu tezgâhtan neyi yanına alırsın?"},
		],
		"choice_prompt": "Defterine ne yazıyorsun?",
		"choices": [
			{"tag": "Şiirsel not", "label": "Yarım simit de bir sofradır.", "speaker": "Hasan Amca", "response": "Doğru. Fazlası değil, paylaşılanı hatırla. Gerisi zaten çabuk unutulur."},
			{"tag": "Sade not", "label": "Sıcak simit, sıcak bir selam.", "speaker": "Hasan Amca", "response": "Bu da yeter evlat. Kimse bu rıhtımdan eli boş dönmesin."},
		],
		"after_note": "Yarım simit de bir sofradır.",
		"next_hint": "Haliç'in karşı yakasına, Galata'nın rıhtımına süzül. Orada saatler vapur düdüğüyle kurulur.",
		"arrival_line": "İlk ışık yandı. Poyraz'ın güvertesinde bir simit kokusu kaldı.",
	},
	{
		"id": "galata",
		"chapter": "II",
		"place": "GALATA",
		"subtitle": "Durmadan İşleyen Saat",
		"title": "Vapur Düdüğüyle Kurulan Saat",
		"theme": "Zaman",
		"voice": "Saatçi Roza",
		"beacon_px": [750.1, 983.7],
		"dock_px": [798.3, 1043.5],
		"label_offset": [64.0, -42.0],
		"accent": "#df9878",
		"item": "Saatçi Roza'nın Yayı",
		"item_desc": "Küçük, bakır bir yay. Avucunda hâlâ hafifçe titriyor.",
		"hook": "Galata'nın arka sokaklarında bir saatçi vardı. Bütün saatleri aynı anda kurmazdı; vapur düdüğünü beklerdi.",
		"lines": [
			{"who": "Kaptan Nuri'nin Defteri", "text": "Galata'nın arka sokaklarında bir saatçi vardı. Bütün saatleri aynı anda kurmazdı; Poyraz'ın düdüğünü beklerdi."},
			{"who": "Roza — Saatçi", "text": "Babam derdi ki: 'Zaman saatlerin içinde değil, insanların birbirini bekleyişindedir.' Ben de öyle yaptım. Her öğlen, vapur düdüğüyle kurardım."},
			{"who": "Roza — Saatçi", "text": "Bir gün düdük duyulmadı. O gün bütün saatlerim durdu. Ama kimse geç kalmadı; herkes birbirini bekledi."},
			{"who": "Kaptan Nuri'nin Defteri", "text": "Zaman, kaçırdığın vapur değil; yanında oturanın hikâyesidir. Bugünün sorusu: Saatini neye kurardın?"},
		],
		"choice_prompt": "Defterine ne yazıyorsun?",
		"choices": [
			{"tag": "Şiirsel not", "label": "Beni bekleyen bir düdüğe.", "speaker": "Roza", "response": "O zaman hiç geç kalmadın. Şimdi o düdük senin elinde; usulca çal."},
			{"tag": "Sade not", "label": "Yanımda oturanın gülüşüne.", "speaker": "Roza", "response": "En doğru zaman bu. Akrep de yelkovan da buna yetişemez."},
		],
		"after_note": "Beni bekleyen bir düdüğe.",
		"next_hint": "Boğaz'ın ortasına, Ortaköy açıklarına sürüklen. Köprünün altında bir keman sesi var.",
		"arrival_line": "Saatçi Roza'nın yayı, Poyraz'ın düdüğüyle aynı anda titredi.",
	},
	{
		"id": "ortakoy",
		"chapter": "III",
		"place": "ORTAKÖY",
		"subtitle": "Köprüdeki Keman",
		"title": "Köprüyü Ayakta Tutan Ses",
		"theme": "Köprü kurmak",
		"voice": "Kemancı Aram",
		"beacon_px": [1282.7, 695.5],
		"dock_px": [1282.7, 714.6],
		"label_offset": [6.0, -40.0],
		"accent": "#8db8df",
		"item": "Kırık Keman Teli",
		"item_desc": "İnce, gümüşi bir tel. Cebinde durmadan bir tını bırakıyor.",
		"hook": "Boğaz'ın iki yakasını beton bir köprü bağlar. Ama insanları birbirine bağlayan şey çoğu zaman bir tel, bir ezgi, bir 'hoş geldin'dir.",
		"lines": [
			{"who": "Kaptan Nuri'nin Defteri", "text": "Boğaz'ın iki yakasını beton bir köprü bağlar. Ama insanları birbirine bağlayan şey çoğu zaman bir teldir, bir ezgi, bir 'hoş geldin'."},
			{"who": "Aram — Kemancı", "text": "Her akşam köprünün ayağına gelirim. Vapur geçerken kemanımı akort ederim. Yolcular duymaz; martılar duyar, su duyar, ben duyarım."},
			{"who": "Aram — Kemancı", "text": "Bir gece telim koptu. Ustam 'yenisini al' dedi. Ben kopardığım teli cebimde taşıdım. Kopan şey de bir hikâyedir, değil mi?"},
			{"who": "Kaptan Nuri'nin Defteri", "text": "Köprü, üzerinden geçenlerle değil; iki yakayı birbirine bağlamayı seçenlerle köprüdür. Bugünün sorusu: Neyi bağlarsın?"},
		],
		"choice_prompt": "Defterine ne yazıyorsun?",
		"choices": [
			{"tag": "Şiirsel not", "label": "Kopmuş olsa da ses veren teli.", "speaker": "Aram", "response": "İşte. Kusuruna rağmen çalan her şey güzeldir. Bu teli sakla; o hâlâ şarkı söylüyor."},
			{"tag": "Sade not", "label": "İki yakayı birbirine bağlayan ezgiyi.", "speaker": "Aram", "response": "O zaman bu akşam köprü biraz daha sağlam. Sen de biraz daha yakınsın."},
		],
		"after_note": "Kopmuş olsa da ses veren teli.",
		"next_hint": "Üsküdar'ın rıhtımına yaklaş. Orada, yıllardır sönmeyen bir fener bekliyor.",
		"arrival_line": "Köprü bir an titredi; sanki uzaktan bir keman sesi geldi.",
	},
	{
		"id": "uskudar",
		"chapter": "IV",
		"place": "ÜSKÜDAR",
		"subtitle": "Rıhtımda Bekleyen Fener",
		"title": "Sabaha Kadar Yanan Cam",
		"theme": "Beklemek",
		"voice": "Meryem",
		"beacon_px": [1124.9, 987.3],
		"dock_px": [1124.9, 961.0],
		"label_offset": [60.0, -28.0],
		"accent": "#78c8bf",
		"item": "Sönmeyen Fener Camı",
		"item_desc": "Avucunda ısınıyor; yıllardır hiç sönmemiş gibi.",
		"hook": "Üsküdar rıhtımında bir kadın, her akşam aynı yerde durur. Elinde küçük bir fener, gözleri denizde.",
		"lines": [
			{"who": "Kaptan Nuri'nin Defteri", "text": "Üsküdar rıhtımında bir kadın, her akşam aynı yerde dururdu. Elinde küçük bir fener, gözleri denizde."},
			{"who": "Meryem — Denizci Annesi", "text": "Oğlum Yakup on yedi yaşındaydı. Bir sabah 'anne, denize açılıyorum' dedi. Ben ona 'dönüşte feneri yakacağım' dedim. O günden beri yakıyorum."},
			{"who": "Meryem — Denizci Annesi", "text": "Bazıları 'boşuna bekliyorsun' der. Ben 'beklemek boşuna değil' derim. İnsan birini beklerken kendi içindeki ışığı da tanır."},
			{"who": "Kaptan Nuri'nin Defteri", "text": "Beklemek, bir kapıyı açık tutmaktır. Bugünün sorusu: Bu feneri nasıl taşırsın?"},
		],
		"choice_prompt": "Defterine ne yazıyorsun?",
		"choices": [
			{"tag": "Şiirsel not", "label": "Dönen her vapura yakılan bir ışık.", "speaker": "Meryem", "response": "Öyleyse artık yalnız değilsin. Fener senin elinde de yanar; gittiğin her yere seninle gelir."},
			{"tag": "Sade not", "label": "Ufka değil, içeriye bakan bir pencere.", "speaker": "Meryem", "response": "İşte o zaman beklemek de bir eve döner. Camı al; soğuk gecelerde sakla."},
		],
		"after_note": "Dönen her vapura yakılan bir ışık.",
		"next_hint": "Son fener Kız Kulesi'nde. Poyraz'ın düdüğünü bu kez sen çalacaksın.",
		"arrival_line": "Fener camı avucunda ısındı. Poyraz, Kız Kulesi'ne doğru başını çevirdi.",
	},
	{
		"id": "kizkulesi",
		"chapter": "V",
		"place": "KIZ KULESİ",
		"subtitle": "Son İskele",
		"title": "Sabaha Kalan Işık",
		"theme": "Devretmek",
		"voice": "Kaptan Nuri",
		"beacon_px": [1051.9, 1043.4],
		"dock_px": [1035.1, 1043.4],
		"label_offset": [-8.0, 34.0],
		"accent": "#f4d49a",
		"item": "Poyraz'ın Düdüğü",
		"item_desc": "Pirinç, ağır ve sıcak. Üzerinde bir isim silinmiş: Nuri.",
		"hook": "Kız Kulesi'nin ışığı yıllardır sabaha karşı söner. Ama bilirim ki, sönen her ışığın ardında onu yeniden yakacak biri vardır.",
		"lines": [
			{"who": "Kaptan Nuri'nin Defteri", "text": "Deniz. Bu satırları yazarken Poyraz'ın güvertesindeyim. Yıl 31 Aralık. Düdüğüm elimde; artık çalmayacağım."},
			{"who": "Kaptan Nuri", "text": "İnsanlar 'son sefer' derken bir şeyin bittiğini sanır. Oysa her sefer, birinin ilk seferidir. Ben sadece bu şehrin hatıralarını taşıdım; onlar da beni."},
			{"who": "Kaptan Nuri", "text": "Kız Kulesi'nin ışığı yıllardır sabaha karşı söner. Ama bilirim ki, sönen her ışığın ardında onu yeniden yakacak biri vardır."},
			{"who": "Kaptan Nuri'nin Defteri", "text": "Şimdi düdük sende. Önce feneri ayarla; sonra onu ne yapacağına karar ver."},
		],
		"choice_prompt": "Poyraz'ın fenerini ne yapacaksın?",
		"choices": [
			{"tag": "Işığı yak", "label": "Yak. Sabaha kadar yansın; Poyraz yeni kaptanıyla yola devam etsin.", "speaker": "Kaptan Nuri", "response": "O zaman düdük artık senin kaptanım. Üç kez çal; şehir seni duysun."},
			{"tag": "Işığı söndür", "label": "Söndür. Poyraz artık limanda dinlensin; hatıralar şehirde yaşasın.", "speaker": "Kaptan Nuri", "response": "İyi ki geldin Deniz. Işığı söndürmek, onu unutmak değildir. Şimdi gerçekten döndün."},
		],
		"after_note": "",
		"next_hint": "",
		"arrival_line": "",
	},
]

const INTRO_PAGES := [
	{
		"bg": "historic.jpg",
		"eyebrow": "31 ARALIK  ·  GÜN BATIMI",
		"title": "Son Sefer",
		"lines": "Şehir, yılın son akşamını yaşıyor. Boğaz'ın suları kurşuni bir maviye bürünmüş; vapur düdükleri birer birer susuyor.\n\nEminönü rıhtımında, eski bir zarf seni bekliyor.",
	},
	{
		"bg": "strait.jpg",
		"eyebrow": "EMİNÖNÜ RIHTIMI  ·  BİR ZARF",
		"title": "Kaptan Nuri'nin Notu",
		"lines": "Zarfın içinde bir bilet var: 00 numara. Katlanmış notta, deden Kaptan Nuri'nin el yazısı:\n\n“Deniz, son seferimi tamamlayamadım. Poyraz'ı al; beş iskelede bıraktığım ışıkları topla.”",
	},
	{
		"bg": "night.jpg",
		"eyebrow": "POYRAZ  ·  BOĞAZ'IN EN SESSİZ VAPURU",
		"title": "Son Gece",
		"lines": "Poyraz, yıllardır Boğaz'ın en sessiz vapuru. Onun düdüğüyle yalnızca martılar ve birkaç eski yolcu uyanır.\n\nBu gece, onun son gecesi olabilir.",
	},
	{
		"bg": "title_bg.jpg",
		"eyebrow": "BEŞ FENER  ·  BEŞ HATIRA",
		"title": "Poyraz'ı Al",
		"lines": "Her iskelede bir hikâye dinleyecek, defterine bir not düşecek ve o feneri yeniden yakacaksın.\n\nSon ışık Kız Kulesi'nde. Ve onu ne yapacağına yalnızca sen karar vereceksin.",
	},
]

const ENDINGS := {
	"kaptan": {
		"eyebrow": "FİNAL  ·  IŞIK YANIYOR",
		"title": "Yeni Kaptan",
		"subtitle": "Poyraz'ın feneri sabaha kadar yanıyor.",
		"bg": "night.jpg",
		"paragraphs": [
			"Düdüğü üç kez çalıyorsun. Ses, Üsküdar'ın rıhtımından Galata'nın çatılarına, oradan Boğaz'ın karanlık sularına yayılıyor.",
			"Poyraz'ın feneri sabaha kadar yanıyor. İlk kez bir vapur, birinin hatıralarını değil, birinin cesaretini taşıyor.",
			"Kaptan Nuri'nin koltuğu artık senin. Şehir uyanırken, sen yeni bir hikâyenin ilk düdüğünü çalıyorsun.",
		],
		"closing": "Deniz, artık kaptansın.",
	},
	"sabah": {
		"eyebrow": "FİNAL  ·  EN AYDINLIK SON",
		"title": "Sabaha Karşı",
		"subtitle": "Işık söndü; şehir parladı.",
		"bg": "title_bg.jpg",
		"paragraphs": [
			"Poyraz'ın fenerini usulca söndürüyorsun. O an Boğaz'da küçük yıldızlar beliriyor: Eminönü'nde sıcacık bir simit tezgâhı, Galata'da durmadan işleyen bir saat, köprünün altında bir keman, Üsküdar'da sönmeyen bir cam.",
			"Hatıralar artık bir vapurun içinde değil; onları taşıyan insanların yüreğinde. Poyraz, rıhtımda dinlenmeye çekilirken ilk kez sessizliği bir vedaya değil, bir başlangıca benziyor.",
			"Sabaha karşı martılar havalanırken, uzaklardan tek bir düdük duyuluyor. Kaptan Nuri'nin sesi: “İyi ki geldin Deniz. Şimdi gerçekten döndün.”",
		],
		"closing": "Işığı söndürmek, onu unutmak değildir.",
	},
	"sessiz": {
		"eyebrow": "FİNAL  ·  SESSİZ RIHTIM",
		"title": "Sessiz Rıhtım",
		"subtitle": "Bazı hikâyeler eksik hatırlanır; ama yine de hatırlanır.",
		"bg": "strait.jpg",
		"paragraphs": [
			"Fener sönüyor. Poyraz, limana sessizce yanaşıyor. Rıhtımda yalnız bir martı, bir de denizin sesi kalıyor.",
			"Bazı soruların cevabını tam yazamadın; bazı ışıkları yarım bıraktın. Ama bu gece boyunca beş iskeleye de yanaştın, beş hikâyeyi de dinledin.",
			"Defterinin son sayfasına tek bir cümle yazıyorsun: “Işığı söndürmek, onu unutmak değildir.” Sabah olduğunda, şehir yine kendi düdükleriyle uyanıyor.",
		],
		"closing": "Poyraz limanda; hikâyeler sende.",
	},
}

const KEYS := [
	["W A S D / Yön tuşları", "Poyraz'ın dümeni"],
	["Sol tık", "Suya rota çiz; parlayan fenere tıkla"],
	["E / Boşluk", "İskeleye yanaş, konuşmayı ilerlet"],
	["1 – 2 / A – D", "Defterine not düş, seçim yap"],
	["Tab / J", "Hatıra Defteri"],
	["Esc", "Duraklat"],
	["M", "Sesi aç / kapat"],
]

static func stop(index: int) -> Dictionary:
	return STOPS[clampi(index, 0, STOPS.size() - 1)]

static func entry_ending(final_choice: int, poetic_count: int) -> String:
	if final_choice == 0:
		return "kaptan"
	if poetic_count >= 4:
		return "sabah"
	return "sessiz"

static func roman_for(index: int) -> String:
	return ROMAN[clampi(index, 0, ROMAN.size() - 1)]

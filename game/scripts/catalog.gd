extends Node
## Dengesiz nesne kataloğu: 64 Türkiye temalı nesnenin (13 peluş mini bebek dahil) fiziksel verileri.
## Kütle (kg), sürtünme (statik ~ Coulomb), sekme, ses malzemesi, kırılganlık.

enum Cat { MUTFAK, OYUNCAK, TAMIRHANE, OFIS, PELUS }

const CAT_NAMES := {Cat.MUTFAK: "Mutfak", Cat.OYUNCAK: "Oyuncaklar", Cat.TAMIRHANE: "Tamirhane", Cat.OFIS: "Ofis & İşyeri", Cat.PELUS: "Peluş Bebekler"}

# id: [ad, kategori, kütle, sürtünme, sekme, ses, kırılır, içi boş, lineer sönüm, açısal sönüm]
const DATA := {
	"KITAP": ["Kalın Roman Kitabı", Cat.MUTFAK, 0.62, 0.70, 0.05, "PAPER", false, false],
	"CAY_BARDAGI": ["İnce Belli Çay Bardağı", Cat.MUTFAK, 0.11, 0.42, 0.10, "GLASS", true, true],
	"CAY_TABAGI": ["Porselen Çay Tabağı", Cat.MUTFAK, 0.09, 0.40, 0.12, "CERAMIC", true, false],
	"CELIK_TENCERE": ["Çelik Tencere", Cat.MUTFAK, 2.60, 0.40, 0.08, "METAL", false, true],
	"ZEYTIN_TENEKESI": ["5L Zeytin Tenekesi", Cat.MUTFAK, 2.15, 0.45, 0.06, "METAL", false, false],
	"CAYDANLIK": ["Emaye Çaydanlık", Cat.MUTFAK, 1.10, 0.42, 0.08, "METAL", false, false],
	"CAM_KAVANOZ": ["Cam Kavanoz", Cat.MUTFAK, 0.38, 0.38, 0.10, "GLASS", true, true],
	"SEKERLIK": ["Kristal Şekerlik", Cat.MUTFAK, 0.42, 0.36, 0.10, "GLASS", true, true],
	"CEZVE": ["Bakır Cezve", Cat.MUTFAK, 0.34, 0.40, 0.08, "METAL", false, false],
	"MERDANE": ["Ahşap Merdane", Cat.MUTFAK, 0.45, 0.55, 0.12, "WOOD", false, false],
	"TERLIK": ["Banyo Terliği", Cat.MUTFAK, 0.14, 0.16, 0.30, "RUBBER", false, false],
	"NOSTALJIK_RADYO": ["Nostaljik Radyo", Cat.MUTFAK, 1.45, 0.55, 0.06, "PLASTIC", false, false],
	"DENGE_BLOKU": ["Denge Bloğu", Cat.OYUNCAK, 0.12, 0.60, 0.15, "WOOD", false, false],
	"TAHTA_KAMYON": ["Tahta Kamyon", Cat.OYUNCAK, 0.55, 0.55, 0.12, "WOOD", false, false],
	"OYUNCAK_ROKET": ["Oyuncak Roket", Cat.OYUNCAK, 0.22, 0.45, 0.20, "PLASTIC", false, false],
	"HARF_KUPU": ["Harf Küpü", Cat.OYUNCAK, 0.11, 0.62, 0.15, "WOOD", false, false],
	"TAVLA_ZARI": ["Büyük Tavla Zarı", Cat.OYUNCAK, 0.09, 0.50, 0.25, "PLASTIC", false, false],
	"TOPAC": ["Topaç", Cat.OYUNCAK, 0.12, 0.45, 0.20, "WOOD", false, false],
	"OYUNCAK_ORDEK": ["Lastik Ördek", Cat.OYUNCAK, 0.08, 0.70, 0.55, "SQUEAK", false, false],
	"BASKET_TOPU": ["Basket Topu", Cat.OYUNCAK, 0.60, 0.75, 0.66, "RUBBER", false, false],
	"KUCUK_TOP": ["Cam Bilye", Cat.OYUNCAK, 0.03, 0.30, 0.35, "GLASS", false, false],
	"TAKIM_CANTASI": ["Metal Takım Çantası", Cat.TAMIRHANE, 2.80, 0.50, 0.05, "METAL", false, false],
	"TERAZI_AGIRLIGI": ["Terazi Ağırlığı", Cat.TAMIRHANE, 3.20, 0.55, 0.03, "METAL", false, false],
	"TAS": ["Kaldırım Taşı", Cat.TAMIRHANE, 1.40, 0.80, 0.05, "STONE", false, false],
	"SPREY_BOYA": ["Sprey Boya", Cat.TAMIRHANE, 0.42, 0.40, 0.10, "METAL", false, false],
	"SARJLI_MATKAP": ["Şarjlı Matkap", Cat.TAMIRHANE, 1.60, 0.60, 0.06, "PLASTIC", false, false],
	"INGILIZ_ANAHTARI": ["İngiliz Anahtarı", Cat.TAMIRHANE, 0.38, 0.35, 0.10, "METAL", false, false],
	"MOTOR_YAGI": ["Motor Yağı", Cat.TAMIRHANE, 0.95, 0.40, 0.08, "PLASTIC", false, false],
	"ARABA_TEKERI": ["Araba Tekeri", Cat.TAMIRHANE, 2.40, 0.86, 0.35, "RUBBER", false, true],
	"ZIMBA": ["Zımba", Cat.OFIS, 0.30, 0.50, 0.08, "METAL", false, false],
	"KLASOR": ["Klasör", Cat.OFIS, 0.85, 0.58, 0.05, "PAPER", false, false],
	"MASA_SAATI": ["Çift Çanlı Masa Saati", Cat.OFIS, 0.40, 0.45, 0.08, "METAL", false, false],
	"NAZAR_BONCUGU": ["Nazar Boncuğu", Cat.OFIS, 0.06, 0.35, 0.10, "GLASS", true, false],
	"KUM_SAATI": ["Kum Saati", Cat.OFIS, 0.36, 0.55, 0.08, "GLASS", true, false],
	"KUPA_BARDAK": ["Porselen Kupa", Cat.OFIS, 0.32, 0.45, 0.08, "CERAMIC", true, true],
	"KALEMLIK": ["Delikli Kalemlik", Cat.OFIS, 0.20, 0.45, 0.10, "METAL", false, true],
	"SILGI": ["Sınav Silgisi", Cat.OFIS, 0.02, 0.85, 0.20, "RUBBER", false, false],
	"BANT_RULOSU": ["Bant Rulosu", Cat.OFIS, 0.08, 0.60, 0.20, "PAPER", false, true],
	"SEMAVER": ["Pirinç Semaver", Cat.MUTFAK, 2.40, 0.42, 0.06, "METAL", false, true],
	"KUMBARA": ["Domuzcuk Kumbara", Cat.OYUNCAK, 0.42, 0.42, 0.08, "CERAMIC", true, true],
	"KARPUZ": ["Yarım Karpuz", Cat.MUTFAK, 1.90, 0.62, 0.04, "MELON", true, false],
	"TAVA": ["Döküm Tava", Cat.MUTFAK, 1.35, 0.50, 0.05, "METAL", false, false],
	"MATRUSKA": ["Matruşka", Cat.OYUNCAK, 0.16, 0.45, 0.12, "WOOD", false, true],
	"ZEKA_KUPU": ["Zekâ Küpü", Cat.OYUNCAK, 0.10, 0.42, 0.12, "PLASTIC", false, false],
	"TUGLA": ["Tuğla", Cat.TAMIRHANE, 2.10, 0.85, 0.03, "STONE", false, false],
	"SAKSI": ["Kaktüs Saksısı", Cat.OFIS, 0.46, 0.70, 0.04, "CERAMIC", true, false],
	"GAZOZ_SISESI": ["Cam Gazoz Şişesi", Cat.MUTFAK, 0.44, 0.38, 0.08, "GLASS", true, false],
	"KONSERVE": ["Salça Konservesi", Cat.MUTFAK, 0.88, 0.42, 0.05, "TIN", false, false],
	"YUMURTA": ["Rafadan Yumurta", Cat.MUTFAK, 0.10, 0.45, 0.05, "CERAMIC", true, false],
	"RESEPSIYON_ZILI": ["Resepsiyon Zili", Cat.OFIS, 0.28, 0.50, 0.06, "METAL", false, true],
	"EKMEK": ["Köy Ekmeği", Cat.MUTFAK, 0.50, 0.80, 0.03, "BREAD", false, false],
	# peluşlar: hafif, kumaş -> yüksek sürtünme, neredeyse hiç sekmez, darbede ezilip geri şişer
	"PELUS_AYICIK": ["Peluş Ayıcık", Cat.PELUS, 0.14, 0.92, 0.04, "PLUSH", false, false],
	"PELUS_VAN_KEDISI": ["Peluş Van Kedisi", Cat.PELUS, 0.16, 0.92, 0.04, "PLUSH", false, false],
	"PELUS_KAPLUMBAGA": ["Peluş Caretta", Cat.PELUS, 0.18, 0.90, 0.03, "PLUSH", false, false],
	"PELUS_SIMIT": ["Peluş Simit", Cat.PELUS, 0.09, 0.95, 0.03, "PLUSH", false, false],
	"PELUS_LOKUM": ["Peluş Lokum", Cat.PELUS, 0.07, 0.95, 0.03, "PLUSH", false, false],
	"PELUS_TAVSAN": ["Peluş Tavşan", Cat.PELUS, 0.12, 0.90, 0.04, "PLUSH", false, false],
	"PELUS_PENGUEN": ["Peluş Penguen", Cat.PELUS, 0.13, 0.88, 0.04, "PLUSH", false, false],
	"PELUS_AHTAPOT": ["Peluş Ahtapot", Cat.PELUS, 0.15, 0.93, 0.03, "PLUSH", false, false],
	"PELUS_DINOZOR": ["Peluş Dinozor", Cat.PELUS, 0.17, 0.90, 0.04, "PLUSH", false, false],
	"PELUS_KUZU": ["Peluş Kuzu", Cat.PELUS, 0.13, 0.95, 0.03, "PLUSH", false, false],
	"PELUS_YUNUS": ["Peluş Yunus", Cat.PELUS, 0.12, 0.85, 0.04, "PLUSH", false, false],
	"PELUS_KELOGLAN": ["Peluş Keloğlan", Cat.PELUS, 0.15, 0.90, 0.04, "PLUSH", false, false],
	"PELUS_MANTAR": ["Peluş Mantar", Cat.PELUS, 0.10, 0.92, 0.03, "PLUSH", false, false],
}

var colliders: Dictionary = {}
var _scenes: Dictionary = {}


func _ready() -> void:
	var f := FileAccess.open("res://assets/models/colliders.json", FileAccess.READ)
	if f:
		colliders = JSON.parse_string(f.get_as_text())


func ids() -> Array:
	return DATA.keys()


func ids_in(c: Cat) -> Array:
	return DATA.keys().filter(func(k): return DATA[k][1] == c)


func is_plush(id: String) -> bool:
	return DATA.has(id) and DATA[id][1] == Cat.PELUS


func display_name(id: String) -> String:
	return DATA[id][0]


func scene(id: String) -> PackedScene:
	if not _scenes.has(id):
		_scenes[id] = load("res://assets/models/%s.gltf" % id.to_lower())
	return _scenes[id]

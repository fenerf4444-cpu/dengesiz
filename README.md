# Dengesiz — 3D Fizik Kule Dizme Oyunu (Android, dikey ekran)

**Oyna:** https://fenerf4444-cpu.github.io/dengesiz/ · **Android APK:** [Sürümler](https://github.com/fenerf4444-cpu/dengesiz/releases)

Türkiye'nin günlük hayatından 51 eşyayı ve 13 peluş mini bebeği gerçek kütle, sürtünme ve ağırlık merkeziyle üst üste dizdiğin,
camların kırıldığı, seslerin malzemeye göre değiştiği bir kule oyunu.

## Teknoloji

| Katman | Seçim |
|---|---|
| Motor | Godot 4.8 (GDScript), Android için **Mobile** renderer (Vulkan) |
| Fizik | Jolt Physics (Godot içinde), 120 Hz adım, bileşik çarpıştırıcılar |
| Modeller | Blender 5.3 (Python ile kodla üretiliyor) → glTF (.glb) |
| Dokular | Python (PIL + numpy) ile prosedürel üretim, Türkçe etiketler |
| Ses | Gerçek kayıtlardan (CC0) kesilen darbe/kırılma sesleri + sentez döngüler, Godot'da 3D konumlu çalma + oda yankısı |
| UI | Claymorphism, Rubik + Alfa Slab One + Material Symbols (hepsi açık lisanslı Google Fonts) |

## Klasörler

```
dengesiz/
  tools/                 # varlık üreticiler (tekrar çalıştırılabilir)
    textures.py          # ahşap, fayans, sıva, etiketler, posterler, takvim, plaka...
    build_models.py      # 64 eşyanın 3D modeli + colliders.json (Blender/bpy)
    blender_lib.py       # torna (lathe), pahlı kutu, ekstrüzyon, malzeme yardımcıları
    sounds.py            # darbe/kırılma/kayma sesleri + müzik döngüsü
    items3.py            # 3. sürümün 13 eşyası; dokuları textures_items3.py
    real_sounds.py       # CC0 kayıtlardan oyun seslerini üretir
  game/                  # Godot projesi
    project.godot
    export_presets.cfg   # Android (arm64) dışa aktarma
    scripts/
      catalog.gd         # 64 eşyanın fizik verisi (kütle, sürtünme, sekme, ses, kırılganlık)
      prop.gd            # RigidBody: model + bileşik çarpıştırıcı + temas gölgesi + darbe sinyali
      room.gd            # oda, masa (5 yüzey), dekor, ışıklar, yansıma probu
      game.gd            # nişan, bırakma, yükseklik ölçümü, süre, kamera, kırılma
      shards.gd          # cam/porselen parçaları + çay sıçraması + çay birikintisi
      fx.gd              # toz, kıvılcım, kırıntı, tüy parçacıkları
      sfx.gd             # ses motoru (hız→şiddet, kütle→perde, masa tok sesi, yankı, müzik gerilimi)
      hud.gd             # lobi, oyun içi HUD, sonuç kartı
      materials.gd       # cam shader'ı, sırlı yüzeyler, saydam bant vb.
      main.gd / shot.gd  # giriş noktası, dokunma girdisi, otomatik ekran görüntüsü senaryoları
    assets/{models,textures,sounds,fonts,ui}
  build/                 # çıkan APK
```

## Varlıkları yeniden üretmek

```bash
python3 tools/textures.py
python3 tools/textures_extra.py                     # peluş kumaş + pencere ışık maskesi
/opt/bpyenv/bin/python tools/build_models.py        # bpy (Blender); AO köşe rengine pişirilir (--no-ao ile hızlı)
python3 tools/sounds.py
godot --headless --path game --import
```

## Ekran görüntüsü / video almak

```bash
# Senaryolar: menu, gameplay, shatter, tall, result, plush, lineup, missions, duel, endless, mresult, stress, yeni, smash, darbe, oda (resim);
# movie, funcs, realmovie (video); modetest (başsız mod testi: godot --headless --path game --fixed-fps 30 -- --shot=modetest)
# Fizik laboratuvarı (başsız):
#   --shot=jittertest   her eşya tek başına, kitap altında, klasör üstünde ve kulede durgun kalıyor mu (titreme ölçümü)
#   --shot=sinema       Kır Geç yakın çekimi (--t=saniye)
#   --shot=smashtest    Kır Geç dalgaları kendiliğinden yıkılmadan duruyor mu, atışla yıkılıyor mu
#   --shot=realtest     cam yerde kırılır mı, peluşa düşünce sağlam mı, kapak düşer mi, topaç/kamyon/saat davranışı
godot --path game --resolution 1080x2340 --fixed-fps 60 -- --shot=gameplay --out=/tmp/gameplay.png
godot --path game --resolution 540x1170 --fixed-fps 30 --write-movie /tmp/demo.avi -- --shot=movie
```

Not: Bulut ortamındaki yazılım GPU'su (llvmpipe), Godot'nun Mobile renderer'ında yönlü ışığı hatalı çiziyor.
Bu yüzden ekran görüntüleri aynı sahne, ışık ve malzemelerle `--rendering-method forward_plus` ile alındı.
Mobile renderer'da olmayan hiçbir efekt (SSAO, SSR, SDFGI) kullanılmıyor; telefonda görüntü aynı ışık modelini kullanır,
ama son kontrol gerçek bir telefonda yapılmalı.

## 3. sürüm
- **13 yeni eşya:** semaver, kumbara, karpuz, tava, matruşka, zekâ küpü, tuğla, kaktüslü saksı, gazoz şişesi, konserve,
  rafadan yumurta, resepsiyon zili, ekmek. Her birinin kendi kırılması var: kumbaradan para, karpuzdan sulu parça,
  yumurtadan sarı, saksıdan toprak çıkar; zil üstüne ne konarsa konsun çalar.
- **Gerçek kayıt sesler:** her malzeme için hafif ve sert katman, dörder çeşit; hız arttıkça katmanlar karışır.
- **Bırakma tepkisi:** toz, kıvılcım, kırıntı, kamera sarsıntısı, komşu bardakların tıngırdaması ve telefon titreşimi
  çarpma enerjisinden (½·m·v²) ve iki malzemenin sertliğinden hesaplanır. Eldeki eşya taşınırken sarkaç gibi salınır.
- **Gerilim:** kule sallanınca kalp atışı, gıcırtı ve ekran kenarının kızarması; son 10 saniyede tik tak; çöküşte ağır çekim;
  kule kurtulursa "UCUZ ATLATTIN!" ve +2 saniye.
- **Kır Geç modu:** süre ve can yok; dokunulan yere gülle fırlatıp kırılgan kuleleri yıkma, zincir sayacı.
- **Geri tuşu:** tarayıcıda ve Android'de oyundan ana menüye döner; ana menüde iki kez basınca çıkar.
- **Açılış görseli:** `game/assets/ui/splash.png` (web yükleme ekranında küçük kopyası `tools/splash.jpg`).
- **Uyarlanabilir müzik:** `tools/music.py` dört katman üretir (taban, ritim, ezgi, gerilim); kule büyüdükçe ve
  tehlike arttıkça karışım değişir.
- **Kır Geç sinematiği:** yükü taşıyan eşyaya nişan alınınca ya da uzun zincirde ağır çekim yakın plan.
- Peluşlar normal oyunda ara sıra (%9) ve üst üste gelmeden çıkar.
- **Seviye ve günün hedefi:** puanla 4 yeni mekân ve 4 yeni masa açılır. Reklam, satın alma ya da ceza yok.

### Ses kaynakları
Darbe, kırılma ve sürtünme kayıtları CC0 (kamu malı) lisanslıdır:
https://github.com/lavenderdotpet/CC0-Public-Domain-Sounds derlemesindeki Kenney, rubberduck ve BB & CaptSubtle paketleri.
Müzik ve bazı döngüler `tools/sounds.py` ile sentezlenir.

## Gerçekçi fizik ve ses (2. sürüm)
- **Titreme düzeltmeleri:** masa saati artık rastgele itilmiyor (çarpınca çanları bir kez tınlar); topaç jiroskobu
  zorla düzeltme yapmıyor, üstüne yük binince durur; kamyon sürtünmesi histerezisli ve uyuyabiliyor; peluş ezilmesi
  salınmadan geri şişer. Jolt çözücü adımları artırıldı (hız 12, konum 4).
- **Malzeme çiftine göre çarpışma:** her yüzeyin sertliği var (peluş, lastik, kâğıt, ahşap, cam, metal, masa, zemin).
  Peluşa düşen bardak kırılmaz ve sesi boğuktur; ağır bir cisim cama düşerse daha kolay kırar.
- **Eşyaya özel kırılma hızı:** ince çay bardağı 1.7 m/s, kalın kavanoz 2.6 m/s, nazar boncuğu 2.9 m/s.
- **Zemin:** masadan düşen eşya artık zemine kadar düşer: tok zemin sesi, cam ve porselen yerde kırılır
  (düşüş bir kez sayılır, yerde kırılması ikinci kez can götürmez).
- **Tencere kapağı:** ayrı fiziksel parça. Sarsılınca tıkırdar, tencere devrilince ya da sert çarpınca düşer;
  kenarı üstüne düşerse giderek hızlanan "Euler diski" tıngırtısıyla oturur.
- **İç sesler:** sprey kutusundaki bilye, kalemlikteki kalemler, takım çantasındaki aletler, şekerlikteki şekerler,
  kum saatinin kumu, zımbanın tıkı, matkabın sert darbede kısa motor sesi, basket topunun tok sekmesi.
- **Yuvarlanma ve kayma sesleri:** bilye, top, merdane, teker, bant, kutular yuvarlanırken; eşyalar kayarken sürtünme sesi.
- **Kusursuz yerleştirme serisi:** bir eşyanın tam ortasına bırakıp sabit kalırsa "MÜKEMMEL ×N";
  Zaman/Stres'te süre ekler, Sonsuz'da her 4 seride +1 can. Titreşim (haptik) geri bildirimi.

## Otomatik yayın
`main` dalına her gönderimde:
- `.github/workflows/deploy-web.yml` oyunu Web için derler ve `gh-pages` dalına koyar (GitHub Pages).
  `NETLIFY_AUTH_TOKEN` sırrı tanımlıysa Netlify'a da yayınlar.
- Aynı iş, `tools/web_split.py` ile dosyaları 25 MB sınırına göre bölüp `cloudflare-pages` dalına koyar;
  Cloudflare Pages'teki `dengesiz` projesi bu dalı izler ve yayınlar.
- `.github/workflows/release.yml`, `gh-pages` dalındaki APK'yı Sürümler sayfasına ekler.

Bir kerelik ayar: Settings → Pages → Branch: `gh-pages`, klasör `/ (root)`.
Netlify için: Settings → Secrets and variables → Actions altına `NETLIFY_AUTH_TOKEN` ekleyin.

## Web (Netlify), elle yayın
Web sürümü Godot "Web" ön ayarıyla (tek iş parçacıklı, WebGL2 / Compatibility çizici) üretilir:
```
godot --headless --path game --export-release "Web" ../build/web/index.html
cd build/web && zip -qr ../dengesiz-web-netlify.zip .
```
`build/web` içinde `netlify.toml` ve `_headers` hazırdır (COOP/COEP başlıkları, `.wasm` türü, önbellek).
Yayınlamak için iki yol:
1. **Netlify Drop:** app.netlify.com/drop sayfasına `build/web` klasörünü (veya zip'i açıp klasörü) sürükleyip bırakın.
2. **CLI:** `npx netlify-cli deploy --dir build/web --prod`

"SIRADAKİ" kartındaki simgeler `assets/ui/icons/` içindedir; modeller değişirse yeniden üretin:
`xvfb-run -a godot --path game --rendering-method forward_plus -- --shot=icons`

## Android

```bash
godot --headless --path game --export-debug "Android" build/dengesiz-debug.apk
```

Google Play için: sürüm (release) imza anahtarını **sen** oluşturup saklamalısın (kaybolursa uygulama güncellenemez),
ardından `--export-release` ile AAB/APK alınır.

## Yapılanlar / sıradakiler

- [x] 51 eşya modeli, gerçek ölçü ve kütlelerle
- [x] Mutfak odası, ceviz masa, ışık/gölge/yansıma, temas gölgeleri
- [x] Zaman Yarışı akışı: nişan çizgisi, destek kalitesi, bırak, değiştir, döndür, hassas nişan, süre, rekor, sonuç kartı
- [x] Cam/porselen kırılması (parçalar + çay sıçraması), malzemeye göre sesler
- [x] 13 peluş mini bebek (tools/plush_models.py): tüylü kumaş malzemesi, darbede ezilip şişme, peluş sesi
- [x] Gerçek işlevler: kamyon tekerlekleri döner/yuvarlanır, topaç dik bırakılınca jiroskopik döner,
      masa saati düşünce çalar ve titreyerek yürür, radyo sarsılınca cızırtılı çalar, devrilen bardaktan çay dökülür,
      çaydanlıktan buhar çıkar
- [x] Tetris döndürme (Çevir/Yatır/Yana, 90°), iniş hayaleti, masa haritası ile her köşeye yerleştirme
- [x] AO pişirme (Cycles -> köşe rengi), pencereden güneş lekesi (ışık maskesi + gölge), hafif alan derinliği
- [x] Diğer 4 oda ve 4 masa seviye atladıkça açılıyor (dekorları mutfağa göre daha sade)
- [x] Modlar: Zaman Yarışı (60 sn), Sonsuz Denge (3 can), 2 Kişilik Düello (aynı telefonda sırayla, 12 sn/sıra,
      kuleden eşya düşüren kaybeder), Görevler (7 kilitli görev: İlk Adım, Peluş Kulesi, Dört Köşe, Hiç Düşürme,
      Kırılmadan, Ağır Sanayi, Usta İşi); rekorlar ve görevler user://dengesiz.cfg'de saklanır (scripts/save.gd)
- [x] Stres modu (90 sn): her 12 sn'de uyarı + olay, her turda daha sert: masa sallanır (AnimatableBody3D,
      eşyalar sürtünmeyle taşınır), pencereden cereyan (F = ½ρCdAv² sürükleme), zincirli yıkım güllesi (2.2 kg sarkaç,
      kulenin en yüksek eşyasını hedefler). Başsız test: --shot=stresstest
- [ ] Geri al / ağır çekim, menteşeli kulplar
- [ ] AI spiker (Firebase AI Logic)
- [ ] Play Store sürüm imzası, mağaza görselleri

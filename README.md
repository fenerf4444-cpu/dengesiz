# Dengesiz — 3D Fizik Kule Dizme Oyunu (Android, dikey ekran)

Türkiye'nin günlük hayatından 38 eşyayı ve 13 peluş mini bebeği gerçek kütle, sürtünme ve ağırlık merkeziyle üst üste dizdiğin,
camların kırıldığı, seslerin malzemeye göre değiştiği bir kule oyunu.

## Teknoloji

| Katman | Seçim |
|---|---|
| Motor | Godot 4.8 (GDScript), Android için **Mobile** renderer (Vulkan) |
| Fizik | Jolt Physics (Godot içinde), 120 Hz adım, bileşik çarpıştırıcılar |
| Modeller | Blender 5.3 (Python ile kodla üretiliyor) → glTF (.glb) |
| Dokular | Python (PIL + numpy) ile prosedürel üretim, Türkçe etiketler |
| Ses | Python ile modal sentez (malzemeye göre darbe, katmanlı kırılma), Godot'da 3D konumlu çalma + oda yankısı |
| UI | Claymorphism, Rubik + Alfa Slab One + Material Symbols (hepsi açık lisanslı Google Fonts) |

## Klasörler

```
dengesiz/
  tools/                 # varlık üreticiler (tekrar çalıştırılabilir)
    textures.py          # ahşap, fayans, sıva, etiketler, posterler, takvim, plaka...
    build_models.py      # 34 nesnenin 3D modeli + colliders.json (Blender/bpy)
    blender_lib.py       # torna (lathe), pahlı kutu, ekstrüzyon, malzeme yardımcıları
    sounds.py            # darbe/kırılma/kayma sesleri + müzik döngüsü
  game/                  # Godot projesi
    project.godot
    export_presets.cfg   # Android (arm64) dışa aktarma
    scripts/
      catalog.gd         # 34 nesnenin fizik verisi (kütle, sürtünme, sekme, ses, kırılganlık)
      prop.gd            # RigidBody: model + bileşik çarpıştırıcı + temas gölgesi + darbe sinyali
      room.gd            # oda, masa (5 yüzey), dekor, ışıklar, yansıma probu
      game.gd            # nişan, bırakma, yükseklik ölçümü, süre, kamera, kırılma
      shards.gd          # cam/porselen parçaları + çay sıçraması + çay birikintisi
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
# Senaryolar: menu, gameplay, shatter, tall, result, plush, lineup, missions, duel, endless, mresult, stress (resim);
# movie, funcs (video); modetest (başsız mod testi: godot --headless --path game --fixed-fps 30 -- --shot=modetest)
godot --path game --resolution 1080x2340 --fixed-fps 60 -- --shot=gameplay --out=/tmp/gameplay.png
godot --path game --resolution 540x1170 --fixed-fps 30 --write-movie /tmp/demo.avi -- --shot=movie
```

Not: Bulut ortamındaki yazılım GPU'su (llvmpipe), Godot'nun Mobile renderer'ında yönlü ışığı hatalı çiziyor.
Bu yüzden ekran görüntüleri aynı sahne, ışık ve malzemelerle `--rendering-method forward_plus` ile alındı.
Mobile renderer'da olmayan hiçbir efekt (SSAO, SSR, SDFGI) kullanılmıyor; telefonda görüntü aynı ışık modelini kullanır,
ama son kontrol gerçek bir telefonda yapılmalı.

## Otomatik yayın (GitHub → Netlify)
`main` dalına her gönderimde `.github/workflows/deploy-web.yml` oyunu Web için derler ve
https://dengesiz-kule.netlify.app adresine yayınlar.

Bir kere kurulum gerekir:
1. Netlify'da kişisel erişim anahtarı oluşturun: app.netlify.com/user/applications → Personal access tokens.
2. GitHub'da bu deponun Settings → Secrets and variables → Actions bölümüne `NETLIFY_AUTH_TOKEN` adıyla ekleyin.

Web için dışa aktarma ayarları (`_headers`, `netlify.toml`) `web_deploy/` klasöründe tutulur.

## Web (Netlify) — elle yayın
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

- [x] 34 nesne modeli, gerçek ölçü ve kütlelerle
- [x] Mutfak odası, ceviz masa, ışık/gölge/yansıma, temas gölgeleri
- [x] Zaman Yarışı akışı: nişan çizgisi, destek kalitesi, bırak, değiştir, döndür, hassas nişan, süre, rekor, sonuç kartı
- [x] Cam/porselen kırılması (parçalar + çay sıçraması), malzemeye göre sesler
- [x] 13 peluş mini bebek (tools/plush_models.py): tüylü kumaş malzemesi, darbede ezilip şişme, peluş sesi
- [x] Gerçek işlevler: kamyon tekerlekleri döner/yuvarlanır, topaç dik bırakılınca jiroskopik döner,
      masa saati düşünce çalar ve titreyerek yürür, radyo sarsılınca cızırtılı çalar, devrilen bardaktan çay dökülür,
      çaydanlıktan buhar çıkar
- [x] Tetris döndürme (Çevir/Yatır/Yana, 90°), iniş hayaleti, masa haritası ile her köşeye yerleştirme
- [x] AO pişirme (Cycles -> köşe rengi), pencereden güneş lekesi (ışık maskesi + gölge), hafif alan derinliği
- [ ] Diğer 4 oda ve 4 masa yüzeyinin görsel cilası (kodu hazır)
- [x] Modlar: Zaman Yarışı (60 sn), Sonsuz Denge (3 can), 2 Kişilik Düello (aynı telefonda sırayla, 12 sn/sıra,
      kuleden eşya düşüren kaybeder), Görevler (7 kilitli görev: İlk Adım, Peluş Kulesi, Dört Köşe, Hiç Düşürme,
      Kırılmadan, Ağır Sanayi, Usta İşi); rekorlar ve görevler user://dengesiz.cfg'de saklanır (scripts/save.gd)
- [x] Stres modu (90 sn): her 12 sn'de uyarı + olay, her turda daha sert: masa sallanır (AnimatableBody3D,
      eşyalar sürtünmeyle taşınır), pencereden cereyan (F = ½ρCdAv² sürükleme), zincirli yıkım güllesi (2.2 kg sarkaç,
      kulenin en yüksek eşyasını hedefler). Başsız test: --shot=stresstest
- [ ] Geri al / ağır çekim, menteşeli kulplar
- [ ] AI spiker (Firebase AI Logic)
- [ ] Play Store sürüm imzası, mağaza görselleri

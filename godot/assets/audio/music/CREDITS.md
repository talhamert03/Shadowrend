# Müzik kaynakları

Tüm parçalar Shadowrend için **Higgsfield (ElevenLabs Music v2.5)** ile özel olarak üretildi
(2026-11-04, Higgsfield ücretli abonelik; çıktılar ticari kullanıma uygundur). Enstrümantal,
"Borderlands tarzı çizgi roman enerjisi + karanlık fantastik" yönergesiyle.

İşleme: baştaki sessizlik kırpıldı, loudnorm ile normalize edildi (döngü parçaları −16 LUFS,
kısa vuruşlar −14 LUFS), döngü parçalarına 0,4 sn giriş / 2,5 sn çıkış yumuşatması, OGG Vorbis q5.

| Dosya | İçerik | Süre |
|---|---|---|
| menu.ogg | Ana menü teması — alçak çello, karanlık koro, uzak savaş davulu, kirli gitar motifi | 90 sn |
| battle_a.ogg | Savaş 1 — punch'lı davul, distorsiyonlu gitar riffleri, karanlık yaylılar, koro vuruşları | 120 sn |
| battle_b.ogg | Savaş 2 — rock davulu, slide gitar, ürkütücü org ve bakır vuruşlar | 120 sn |
| boss.ogg | Boss — taiko ve orkestral vurmalılar, ağır gitar, karanlık koro | 90 sn |
| victory.ogg | Zafer vuruşu — bakır + gitar power chord | ~10 sn |
| defeat.ogg | Yenilgi vuruşu — alçalan yaylılar, sönen koro, son davul | ~8 sn |

Önceki CC0 OpenGameArt parçaları git geçmişinde duruyor.


## 2026-11-05 yenileme
menu, battle_a, battle_b ve boss parçaları oyuncu geri bildirimiyle (menü sakin/rahatsız etmeyen, savaş
müziği efektleri bastırmayan) **ElevenLabs Music API** ile yeniden üretildi (ücretli abonelik, ticari kullanım).
Ortalama seviye menü −21 dB, savaş −21,5 dB, boss −20,5 dB (eskiden −17…−19 dB); OGG Vorbis q6.

## 2026-12-21 cızırtı düzeltmesi
Tüm müzikler ve efektler 48 kHz’e (soxr, yüksek hassasiyet) çevrildi; proje karışım hızı her platformda 48 kHz.
Motor artık yeniden örneklemiyor (44,1→48 kHz kübik örnekleme tizlerde cızırtı bırakıyordu). Efektler yeniden sıkıştırmasız PCM.

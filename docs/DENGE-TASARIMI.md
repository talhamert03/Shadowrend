# Shadowrend — Oynanış ve Denge Tasarımı (v7, Aralık 2026)

Bu belge oyunun "neden böyle" sorusuna cevaptır: bölüm uzunluğu, boss'lar, kahraman gücü,
ekipman ve basma (+) sisteminin birbirine nasıl bağlandığı. Sayılar denge botuyla ölçüldü
(`tools/balance/botrun.py`, oyun içi `bot=1`, `bench=`, `bossbench=`).

## 1. Temel ilke: Vampire Survivors döngüsü

Bu türde keyif üç şeyden gelir:

1. **Kısa, yoğun koşular.** Oyuncu 2–4 dakikada bir sonuç alır. Uzun bölümler gündelik oyuncuyu yorar.
2. **Koşu içinde sık güçlenme.** Kabaca 15–20 saniyede bir kart seçilir ve kahraman ekrandaki sürüyü
   eritmeye başlar. "Güçlendim" hissi koşunun kendisidir.
3. **Koşular arası kalıcı ilerleme.** Kahraman seviyesi, ekipman ve basma bir sonraki dünyanın
   kapısını açar. Kalıcı güç koşunun yerine geçmez, onu hızlandırır.

Bunların üzerine **boss** gelir. Boss, sürü temizlemenin tekdüzeliğini kıran bir sınavdır.
Uyarılı saldırıları okumak ve kaçmak gerektirir. Ödül duygusu buradan gelir.

## 2. Bölüm yapısı (her dünyada 10 görev)

| Görev | Tür | Dalga | Süre (boss hariç) |
|---|---|---|---|
| 1–4 | Hayatta kal / Av | 4–5 | 2:15–2:40 |
| **5** | **Rakip boss** (başka diyarın devi istila eder) | 4 | ~1:30 + boss |
| 6–7 | Hayatta kal / Av | 5 | 2:50–3:00 |
| **8** | **Rakip boss** | 4 | ~1:30 + boss |
| 9 | Hayatta kal | 6 | 3:15 |
| **10** | **Dünya boss'u** | 5 | ~2:00 + boss |

Dünya 1'in ilk 4 görevi öğreticidir: 1:30 → 2:00 → 2:20 → 2:40.

- Eskiden görevler ~5,5 dakikaydı. Artık 2–4 dakika.
- XP %25 hızlandı. Koşu içinde Sv 10–15'e çıkılır; kart temposu korunur.
- **Totem savunması kaldırıldı.** Yerine 5. ve 8. görevlerde rakip boss gelir. Haritada bu adalar
  kafatası mührüyle işaretlenir.
- **Dalga sonu:** sürü artık ölmüyor. Düşmanlar kahramandan kaçıp ekrandan çıkar. Bu sırada temas
  hasarı yapmaz. Yerdeki ruhlar kahramana çekilir, canın %12'si dolar.

## 3. Boss'lar

Dokuz yeni dev boss Meshy ile yapıldı: model, iskelet ve ağır yürüyüş, yer darbesi, büyü klipleri.
Batak Anası (ejderha) eski modeliyle kaldı.

| Dünya | Boss | Hamleleri |
|---|---|---|
| 1 | Kadim Hasatçı | hücum · mermi halkası · yer darbesi · çağırma |
| 2 | Kor Çobanı | deprem · yelpaze · hücum · yer darbesi |
| 3 | Batak Anası | zehir tükürüğü · sıçrama (eski ejder zekâsı) |
| 4 | Kızıl Piskopos | nova · yelpaze · çağırma · deprem |
| 5 | Hiçlik Kralı | sıçrama · halka · hücum · nova |
| 6 | Gök Yargıcı | yer darbesi · yelpaze · sıçrama · deprem |
| 7 | Tuz Muhafızı | yer darbesi · hücum · deprem · çağırma |
| 8 | Ayaz Lordu | nova · sıçrama · yelpaze · yer darbesi |
| 9 | Fildişi Bahçıvan | çağırma · deprem · halka · hücum |
| 10 | Çarkın İlk Dişi | nova · yer darbesi · sıçrama · yelpaze · deprem |

**Kurallar**

- Her hamlenin önce görünür bir uyarısı vardır: zemin halkası, yön şeridi ya da "!".
  Boss o sırada durur. Animasyonun vuruş karesi uyarının bittiği ana denk gelir.
- Hamleler karıştırılmış sırayla gelir; aynı hamle art arda gelmez.
- Can %60'ın altına inince **öfke** evresi başlar, %30'un altında **son çırpınış**. Evre değişince
  1,6 sn "zayıf an" olur ve boss bu sırada %50 fazla hasar alır. Hamleler sıklaşır:
  2,3 → 1,8 → 1,4 sn.
- **Süre hedefi:** beklenen güçteki oyuncu (bot becerisi 0,5) dünya boss'unu ~50 sn'de, rakip
  boss'u ~30 sn'de devirir. Gündelik oyuncu için bu 1–2 dakikadır.
- **v7 düzeltmesi:** v6 ölçümünden sonra dalga sonunda ruhların otomatik toplanması kaldırılmıştı.
  Kahraman belirgin zayıf kaldı ve bot boss görevlerini hiç kazanamadı (0/17). v7'de:
  - Dalga bitince tüm ruhlar kahramana çekilir ve canın %12'si dolar. Boss gelirken %30'u dolar.
  - Seviye eğrisi `6·1,2^(sv−1) + 4·sv − 3`: ilk kartlar çok daha hızlı gelir.
  - Boss can çarpanı D1'de ×0,24, D2–D10'da ×0,29 → ×0,81. Rakip boss bunun ×0,85'i.
  - Boss vuruşu ilk dünyalarda yumuşaktır (D1 ×0,50 → D4+ ×0,8).
  - Silahlar, dibinde başka düşman yokken menzildeki boss'u hedefler. Eskiden hasarın
    yalnız üçte biri boss'a gidiyordu.
  - **Yakın dövüşçüler** her vuruşu yarı alır, öldürdükçe canının %0,8'ini geri kazanır ve boss'a
    %50 fazla vurur. Risk alan oyun biçimi böyle ödüllenir.
- **Botun kaybetme oranı:** boss görevlerinde ~%20. Boss bir sınav olmalı, ama beklenen güçte
  geçilebilmeli.

## 4. Kahraman gücü ve nadirlik

**Hedef güç** (Sıradan = 1,00 kabul edilir): Yaygın 1,12 · Epik 1,25 · Efsanevi 1,40.
Nadirlik "daha iyi" demek, ama Sıradan bir kahraman ustaca oynanınca Efsanevi'ye yetişebilmeli.
Fark %40'ı geçerse alt nadirlikler çöp olur.

**Ölçüm.** Her kahraman için iki test yapıldı: kalabalık testi (D4, bot oynar, yalnız imza silahı,
40 sn) ve boss tek hedef testi (D4 boss'u, 40 sn). İkisi birleştirilip güç puanı çıkarıldı:
`kalabalık^0,55 × boss^0,45`. Ardından imza silahı gücü (`sigDmg`) iki turda, adım sınırlı
olarak hedefe çekildi.

**Sonuç (nadirlik medyanları)**

| | Sıradan | Yaygın | Epik | Efsanevi |
|---|---|---|---|---|
| önce | 1,00 | 0,82 | 0,95 | 1,45 |
| sonra | 0,92 | 1,09 | 1,22 | 1,70 |

Eskiden Yaygın ve Epik kahramanlar Sıradan'ın altında kalıyordu. Artık sıra doğru.

**Öne çıkan değişiklikler**

- **Bataklık Cadısı** (Epik):
  - Sorun: kazanı yakın menzilli, kaçarken boss'a tek hedef hasarı Sapancı'nın yarısıydı (55 vs 116).
  - Değişiklik: imza +%32, can +12, zırh +1.
- **Sapancı** (Sıradan): imza −%5. Erken oyunda ve boss'ta Epik kahramanları geçiyordu.
- **Güçlenenler** (çok zayıftı):
  - Bumerangçı +%35
  - Fenerci +%65
  - Gül Cadısı +%60
  - Canavar Avcısı +%35
  - Kemik Efendisi +%65
  - Totem Şamanı +%65
  - Zaman Bekçisi +%65
  - Kuzgun Lordu +%63
  - Ayaz Gelini +%65
- **Zayıflayanlar** (aşırı güçlüydü):
  - Kara Delik Cadısı −%34
  - Yıldız Çağıran −%25
  - Ak Kılıç −%17
  - Tırpancı −%16
  - Örs Ustası −%15
  - Alevci −%18
  - Prizma −%12
  - Cellat −%12

**Kahramanların kimliği korundu.** Değişen yalnız güç düzeyi; oynanış rolü aynı kaldı:

| Rol | Kahramanlar |
|---|---|
| Kalabalık temizleyiciler | Alevci, Kara Delik, Yıldız |
| Tek hedef uzmanları | Sapancı, Canavar Avcısı, Ay Okçusu |
| Yakın dövüşçüler (dayanıklı) | Savaşçı, Baltacı, Örs Ustası |

Kalabalık temizleyiciler boss'ta daha yavaştır. Tek hedef uzmanları sürüde zorlanır.

## 5. Kalıcı ilerleme: kahraman seviyesi · ekipman · basma

Gündelik oyuncunun beklenen eğrisi (bot matrisi bununla oynar):

| Dünya | Kahraman Sv | Ekipman (nadirlik:seviye) |
|---|---|---|
| 1 | 1 | — |
| 2 | 3 | Yaygın:2 |
| 3 | 4 | Nadir:2 |
| 4 | 5 | Nadir:3 |
| 5–6 | 6 | Nadir–Epik:3 |
| 7–8 | 7 | Epik:4 |
| 9–10 | 8 | Efsanevi:3–4 |

**Kahraman seviyesi.** Seviye başına +%11 hasar, +%13 can, +%3 saldırı hızı. Sv8'de toplam
+%77 hasar ve +%91 can. Bu, dünya can çarpanının (D1 ×1,0 → D10 ×3,6) yaklaşık yarısını karşılar.

**Ekipman.**
- Nadirlik bütçesi: 6 / 11 / 16 / 23 / 30 puan.
- Seviye başına statlar ×1,12.
- Silah yuvası tam ağırlık, zırh/eldiven/çizme ×0,75.
- Ekipman eğrinin geri kalanını kapatır.

**Basma (+0 → +7).**
- +7'de eşya statları ×1,28. Kahramanın toplam gücüne etkisi ~%8–10.
- Başarı şansı adım başına −%10. +4 ve sonrasında başarısızlık eşyayı +0'a düşürür.
- Bu bir altın harcama alanı ve ince ayar katmanıdır, ilerlemenin kendisi değildir. Bilerek
  küçük tutuldu: +7 olmadan da her dünya geçilebilir. +7 ile bir dünya erken geçilir ama
  hiçbir zaman "zorunlu" olmaz.

**Kontrol (bot, beklenen güç, beceri 0,5).**
- **v7 (56 koşu, 14 farklı kahraman):** boss görevlerinin %75'i kazanıldı. D1–D4: 29/32,
  D6–D10: 13/24. İlk dünyalar cömert, son dünyalar sınav.
- Hayatta kal görevlerinde bot neredeyse hep kazanır, en düşük canı %40–100 arasında kalır.
- Zorluk boss'larda yoğunlaşır. Bu bilinçli bir tercih.

## 6. Bundan sonra izlenecekler

- Gerçek oyuncu verisi. Ayarlar → Performans Raporu ve bulut kaydında dünya başına deneme sayısı.
  Bir boss 3+ denemede geçiliyorsa canı %15 indir.
- Kahraman başına kazanma oranı. Bir kahraman nadirlik hedefinden %25+ saparsa `sigDmg` ile düzelt.
  Tek turda en fazla ±%20.
- Ölçüm komutları:
  ```
  # boss tek hedef (kahraman yerinde)
  autorun char=<id> world=4 mission=10 wave=5 god=1 lvl=5 gear=2:3 speed=8 bossbench=40
  # kalabalık (yalnız imza silahı)
  autorun bot=1 char=<id> world=4 mission=6 wave=4 god=1 lvl=5 gear=2:3 speed=8 bench=40 whp=4,0.4
  # tam koşu matrisi
  tools/balance/botrun.py out.jsonl <kahramanlar> <dünyalar> <görevler> <tohum>
  ```

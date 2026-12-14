# AKBABA – NSI Örüntü Ölçümü Analiz Arayüzü

NSI2000 programının dışa aktardığı 25 far-field metin dosyasını (5 port × 5 frekans)
okuyup `.mat` dosyalarına dönüştüren, ardından `AKBABA_Sonuc_Analiz_orjinal.m` ile aynı
hesapları yapıp sonuç dosyasını yazan MATLAB arayüzü. Görünüm ve rapor biçimi CENK IFF
arayüzüyle (`IFF_Analiz_GUI`) aynıdır.

## Kullanım

```matlab
AKBABA_Analiz_GUI
```

1. TEÜ Seri Numarası, Personel İsim Soyisim ve Personel Sicil Numarası alanlarını doldurun
   (stok numarası, test tarihi ve yazılım versiyonu otomatik gelir).
2. **Analiz** butonuna basın ve 25 metin dosyasının bulunduğu `SN<No>` klasörünü seçin.
3. Arayüz:
   - 25 metin dosyasını okur ve aynı klasöre 25 `.mat` dosyası yazar,
   - bu `.mat` dosyalarını analiz eder,
   - sonuçları tabloda ve grafiklerde gösterir,
   - sonuç dosyasını aynı klasöre yazar: `NSI_OruntuOlcum_Analiz_AB-7958-0082_SN<No>.txt`.

Okuma sürerken durum çubuğundaki **Durdur** butonuyla işlem durdurulabilir. Klasörde aynı
metin dosyalarından daha önce oluşturulmuş güncel `.mat` dosyaları varsa arayüz bunların
yeniden okunmadan kullanılıp kullanılmayacağını sorar. Eski okuma programıyla oluşturulmuş
aynı adlı `.mat` dosyalarının üzerine yazmadan önce de onay ister.

İlk çalıştırmada `AKBABA_Analiz_GUI.fig` yoksa `AKBABA_Analiz_GUI_FigOlustur` tarafından
oluşturulur; yerleşim daha sonra GUIDE ile düzenlenebilir (`guide AKBABA_Analiz_GUI`).

## Grafikler

Listeden seçilen grafikte 5 frekansın kesitleri üst üste çizilir; **Ayrı Pencerede Aç** ile
büyütülüp kaydedilebilir.

| Grafik | Kesit | 0 dB |
|---|---|---|
| SUM, SLB – Azimut / Elevasyon Örüntüsü | Orijinal analizdeki kesitler: portun tepe noktasından geçer, açı tepe noktasına göre | Kesitin tepe değeri |
| DIFF1, DIFF2 – Azimut / Elevasyon Örüntüsü | Aynı frekanstaki SUM tepe noktasından geçer, açı SUM tepe noktasına göre | Portun ±10° bölgesindeki en yüksek seviyesi |
| SUM, DIFF1, DIFF2, SLB, SGH – Roll0 / Roll90 | Izgara merkezinden (Az = El = 0°) geçer. Düz çizgi Roll0, kesikli çizgi Roll90; gölgeli alan cross-pol penceresi (87:0.5:93, yani ±3°); kutuda hesaplanan cross-pol değerleri | SUM/DIFF: ±10° bölgesindeki, SLB/SGH: tüm ızgaradaki en yüksek Roll0 seviyesi |

Grafik tanımları `AKBABA_OruntuAnaliz.m` içindeki `local_BosGrafik` fonksiyonundadır. Grafikler
yalnızca görüntüleme içindir; ölçüm sonuçlarını ve raporu etkilemez.

## Dosyalar

| Dosya | Görev |
|---|---|
| `AKBABA_Analiz_GUI.m` | Arayüz (GUIDE biçimi) |
| `AKBABA_Analiz_GUI_FigOlustur.m` | `.fig` yerleşimini oluşturur |
| `AKBABA_DosyaBul.m` | SN klasöründeki 25 metin dosyasını bulur, `.mat` adlarını belirler |
| `AKBABA_NSIOku.m` | Tek bir NSI2000 metin dosyasını tek geçişte okur (denetimli) |
| `AKBABA_MatOlustur.m` | 25 metin dosyasını `.mat` dosyalarına dönüştürür |
| `AKBABA_OruntuAnaliz.m` | Analiz; **tüm sabitler ve limitler** `local_Sabitler` içinde |
| `AKBABA_SonucRaporuYaz.m` | Sonuç dosyasını yazar (UTF-8, CRLF) |
| `FindBW.m`, `findpeaks2D.m` | Orijinal yardımcı fonksiyonlar (değiştirilmedi) |
| `dogrulama/` | Doğrulama betikleri (arayüz kullanmaz) |

Beklenen metin dosyası adları: `AKBABA_AB-7958-0082_<PORT>_Frek<FREKANS>.txt`
(PORT: SUM, DIFF1, DIFF2, SLB, SGH; FREKANS: 34.4, 34.7, 35, 35.3, 35.6).
`.mat` adları eski okuma programıyla aynıdır: `AKBABA_AB-7958-0082_SUM_Frek34_4.mat`.

## Orijinal kodlara göre farklar

- **Okuma:** Her dosya `dlmread` ile 1801 × 2 kez değil, tek geçişte okunur. Satır sayısı ve
  her satırın Az/El açısı başlıktaki ızgarayla denetlenir; eksik, fazla, kaymış veya bozuk
  satır varsa hangi dosyada ve satırda olduğu belirtilerek hata verilir.
- **Eksen düzeni:** Eski okuma programı matrisleri satır = Az, sütun = El düzeninde
  kaydediyordu; analiz kodu ise satır = El bekliyor (HPBW ve SLB genişliklerinde Az/El yer
  değiştiriyordu). Yeni `.mat` dosyaları analiz kodunun beklediği düzendedir ve
  `EksenDuzeni = 'El_Az'` değişkenini içerir. Bu değişkeni içermeyen eski `.mat` dosyaları
  analizde otomatik olarak transpoze edilir.
- **SLB hüzme genişliği:** Orijinaldeki 18001 × 18001 ızgara (~8 GB) yerine aynı ızgara
  yalnızca tepe noktası çevresinde ve tepe noktasından geçen satır/sütunlarda hesaplanır.
  Sonuç orijinalle aynıdır (bkz. Doğrulama).
- **Rapora eklenenler:** SGH cross-pol, SGH SLL ve SLB cross-pol (limitsiz, bilgi amaçlı).
- **Grafiklere eklenenler:** Orijinaldeki 4 grafiğe (SUM ve SLB Azimut/Elevasyon) ek olarak
  DIFF1/DIFF2 örüntü kesitleri ve 5 portun Roll0 / Roll90 karşılaştırma kesitleri.
- **Değerlendirme:** Her test her frekans için ayrı değerlendirilir; SUM SLL'de (orijinaldeki
  gibi) 5 frekansın ortalaması değerlendirilir. Değerlendirme biçimi `local_Sabitler`'deki
  `Kapsam` sütunundan değiştirilebilir (`'frekans'` / `'ortalama'`).

## Doğrulama (gerçek veriyle, MATLAB'da)

`dogrulama` klasörünü MATLAB yoluna ekleyin:

```matlab
addpath('dogrulama')
% Yeni okuyucu, eski okuma programının .mat dosyalarıyla bit düzeyinde aynı mı?
% (Eski .mat dosyalarını önce ayrı bir klasöre kopyalayın.)
AKBABA_Dogrula_Okuma('C:\...\SN4', 'C:\...\SN4_eski_mat')
% Yeni analiz, orijinal kodun hesaplarıyla aynı mı? (~10 GB boş bellek gerekir)
AKBABA_Dogrula_Analiz('C:\...\SN4')
```

`AKBABA_SentetikVeriOlustur` gerçek veri olmadan test için NSI2000 biçiminde yapay dosyalar
üretir.

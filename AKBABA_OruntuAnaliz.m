function R = AKBABA_OruntuAnaliz(matDosyalari, ilerlemeFcn, degisiklik)
%AKBABA_ORUNTUANALIZ AKBABA NSI örüntü ölçümü analizi (5 port x 5 frekans).
%
%   R = AKBABA_OruntuAnaliz(MAT) AKBABA_MatOlustur'un ürettiği .mat
%   dosyalarını okur ve AKBABA_Sonuc_Analiz_orjinal.m'deki hesapları aynı
%   yöntemlerle yapar:
%       - Cross-pol: Roll0 - Roll90 farkının 87:0.5:93 penceresindeki
%         ortalaması (SUM, DIFF1, DIFF2, SGH, SLB)
%       - SLL: findpeaks2D (SUM, SGH)
%       - SUM -3 dB hüzme genişliği (Azimut / Elevasyon)
%       - SLB -10 dB hüzme genişliği (Azimut / Elevasyon)
%       - Kazanç: port maks. seviyesi - SGH maks. seviyesi + SGH kazancı
%         (SUM, DIFF1, DIFF2, SLB)
%   ve sonuçları limitlerle karşılaştırır.
%
%   MAT alanları: MAT.SUM, MAT.DIFF1, MAT.DIFF2, MAT.SLB, MAT.SGH. Her alan,
%   frekans sırasıyla (R.Sabitler.FrekansMetin) .mat dosya yollarını içeren
%   1 x 5 hücre dizisidir. Eski okuma_dual_pol_180derece.m ile oluşturulmuş
%   (EksenDuzeni değişkeni olmayan) .mat dosyaları otomatik transpoze edilir.
%
%   R = AKBABA_OruntuAnaliz() yalnızca sabitleri ve test tanımlarını
%   döndürür (değerler NaN). Arayüzdeki boş tablo ve bilgi alanı için.
%
%   R = AKBABA_OruntuAnaliz(MAT, ILERLEMEFCN) her dosyada
%   ILERLEMEFCN(oran, mesaj) fonksiyonunu çağırır (oran: 0..1).
%
%   R = AKBABA_OruntuAnaliz(MAT, ILERLEMEFCN, DEGISIKLIK) DEGISIKLIK
%   yapısındaki alanlarla sabitleri değiştirir (yalnızca doğrulama amaçlı).
%
%   SABİT DEĞERLER (frekanslar, SGH kazanç tablosu, limitler, pencereler)
%   bu dosyadaki local_Sabitler fonksiyonundadır.
%
%   Çıktı R:
%       R.Sabitler   : sabitler (local_Sabitler)
%       R.Olcum      : hesaplanan değerler, orijinal koddaki değişken
%                      adlarıyla (Sum_Cross_pol_meas, SumGain, ...), 1 x 5
%       R.Grafik(i)  : arayüzdeki grafik listesi (sıra = liste sırası), her
%                      birinde 5 frekansın normalize kesitleri:
%                      - SUM, DIFF1, DIFF2, SLB Azimut / Elevasyon örüntüsü
%                      - SUM, DIFF1, DIFF2, SLB, SGH Roll0 / Roll90 kesitleri
%                      (ayrıntılar: local_BosGrafik)
%       R.Testler(i) : test tanımları, değerleri ve GEÇTİ/KALDI sonuçları
%       R.Uyarilar   : uyarı metinleri (hücre dizisi)
%       R.Bos        : true ise yalnızca tanımlar (değer yok)
%       R.GenelSonuc : limitli testlerin tümü geçtiyse true
%
%   Bkz. AKBABA_MatOlustur, AKBABA_SonucRaporuYaz, AKBABA_Analiz_GUI

K = local_Sabitler();
if nargin >= 3 && ~isempty(degisiklik)
    alanlar = fieldnames(degisiklik);
    for i = 1:numel(alanlar)
        K.(alanlar{i}) = degisiklik.(alanlar{i});
    end
end
K.HPBWIzgara = K.HPBWAralik(1):K.HPBWAdim:K.HPBWAralik(2);   % 80:0.01:100
K.SLBIzgara  = K.SLBAralik(1):K.SLBAdim:K.SLBAralik(2);      % 0:0.01:180

if nargin == 0 || isempty(matDosyalari)
    R = local_SonucOlustur(K, [], local_BosGrafik(K), {});
    return;
end
if nargin < 2 || isempty(ilerlemeFcn)
    ilerlemeFcn = @(oran, mesaj) [];
end

local_BagimlilikKontrol();
local_DosyaListesiKontrol(matDosyalari, K);

nF = numel(K.Frekans_GHz);
bos = nan(1, nF);
O = struct();
alanlar = {'Sum_Cross_pol_meas', 'Diff1_Cross_pol_meas', 'Diff2_Cross_pol_meas', ...
    'SGH_Cross_pol_meas', 'SLB_Cross_pol_meas', 'Sum_SLL_meas', 'SGH_SLL_meas', ...
    'Sum_HPBWaz_meas', 'Sum_HPBWel_meas', 'SLB_TdBBWaz_meas', 'SLB_TdBBWel_meas', ...
    'maxsumlevel', 'maxsghlevel', 'maxdiff1level', 'maxdiff2level', 'maxslblevel'};
for i = 1:numel(alanlar)
    O.(alanlar{i}) = bos;
end
G = local_BosGrafik(K);
uyarilar = {};
devrikler = {};                 % eski düzende olup transpoze edilen dosyalar

% Sorgu ızgaraları (AKBABA_Sonuc_Analiz_orjinal.m ile aynı)
[Az_ang1, El_ang1] = meshgrid(K.CPPencere, K.CPPencere);
[Az_ang_interp, El_ang_interp] = meshgrid(K.HPBWIzgara, K.HPBWIzgara);
Az_ang2 = K.HPBWIzgara;
El_ang2 = K.HPBWIzgara;

nAdim = numel(K.Portlar) * nF;
adim  = 0;
for k = 1:nF
    fm = K.FrekansMetin{k};

    % --- SUM ----------------------------------------------------------------
    ilerlemeFcn(adim/nAdim, sprintf('Analiz: SUM %s GHz (%d/%d)...', fm, adim+1, nAdim));
    [S, devrikler] = local_MatYukle(matDosyalari.SUM{k}, 'SUM', fm, devrikler);
    [O.Sum_Cross_pol_meas(k), O.maxsumlevel(k)] = local_CrossPol(S, Az_ang1, El_ang1);
    O.Sum_SLL_meas(k) = local_SLL(S);
    [O.Sum_HPBWaz_meas(k), O.Sum_HPBWel_meas(k), kesitAz, kesitEl, sumTepe] = ...
        local_SumHPBW(S, Az_ang_interp, El_ang_interp, Az_ang2, El_ang2, K);
    G(local_GI(G, 'oruntu', 'SUM', 'Az')).Egri(k, :) = kesitAz;
    G(local_GI(G, 'oruntu', 'SUM', 'El')).Egri(k, :) = kesitEl;
    G = local_CaprazKesitEkle(G, S, 'SUM', k);
    clear S;
    adim = adim + 1;

    % --- SGH ----------------------------------------------------------------
    ilerlemeFcn(adim/nAdim, sprintf('Analiz: SGH %s GHz (%d/%d)...', fm, adim+1, nAdim));
    [S, devrikler] = local_MatYukle(matDosyalari.SGH{k}, 'SGH', fm, devrikler);
    [O.SGH_Cross_pol_meas(k), O.maxsghlevel(k)] = local_CrossPol(S, Az_ang1, El_ang1);
    O.SGH_SLL_meas(k) = local_SLL(S);
    G = local_CaprazKesitEkle(G, S, 'SGH', k);
    clear S;
    adim = adim + 1;

    % --- DIFF1 --------------------------------------------------------------
    ilerlemeFcn(adim/nAdim, sprintf('Analiz: DIFF1 %s GHz (%d/%d)...', fm, adim+1, nAdim));
    [S, devrikler] = local_MatYukle(matDosyalari.DIFF1{k}, 'DIFF1', fm, devrikler);
    [O.Diff1_Cross_pol_meas(k), O.maxdiff1level(k)] = local_CrossPol(S, Az_ang1, El_ang1);
    G = local_FarkKesitEkle(G, S, 'DIFF1', k, sumTepe);
    G = local_CaprazKesitEkle(G, S, 'DIFF1', k);
    clear S;
    adim = adim + 1;

    % --- DIFF2 --------------------------------------------------------------
    ilerlemeFcn(adim/nAdim, sprintf('Analiz: DIFF2 %s GHz (%d/%d)...', fm, adim+1, nAdim));
    [S, devrikler] = local_MatYukle(matDosyalari.DIFF2{k}, 'DIFF2', fm, devrikler);
    [O.Diff2_Cross_pol_meas(k), O.maxdiff2level(k)] = local_CrossPol(S, Az_ang1, El_ang1);
    G = local_FarkKesitEkle(G, S, 'DIFF2', k, sumTepe);
    G = local_CaprazKesitEkle(G, S, 'DIFF2', k);
    clear S;
    adim = adim + 1;

    % --- SLB ----------------------------------------------------------------
    ilerlemeFcn(adim/nAdim, sprintf('Analiz: SLB %s GHz (%d/%d)...', fm, adim+1, nAdim));
    [S, devrikler] = local_MatYukle(matDosyalari.SLB{k}, 'SLB', fm, devrikler);
    [O.SLB_Cross_pol_meas(k), O.maxslblevel(k)] = local_CrossPol(S, Az_ang1, El_ang1);
    [O.SLB_TdBBWaz_meas(k), O.SLB_TdBBWel_meas(k), kesitAz, kesitEl] = local_SLBGenislik(S, K);
    G(local_GI(G, 'oruntu', 'SLB', 'Az')).Egri(k, :) = kesitAz;
    G(local_GI(G, 'oruntu', 'SLB', 'El')).Egri(k, :) = kesitEl;
    G = local_CaprazKesitEkle(G, S, 'SLB', k);
    clear S;
    adim = adim + 1;
end

% --- Kazanç (orijinal: SGHSpline ve maxXXXlevel farkları) ---------------------
O.SGHSpline = spline(K.SghKazancTablosu(:, 1), K.SghKazancTablosu(:, 2), K.Frekans_MHz);
O.SumGain   = O.maxsumlevel   - O.maxsghlevel + O.SGHSpline;
O.Diff1Gain = O.maxdiff1level - O.maxsghlevel + O.SGHSpline;
O.Diff2Gain = O.maxdiff2level - O.maxsghlevel + O.SGHSpline;
O.SLBGain   = O.maxslblevel   - O.maxsghlevel + O.SGHSpline;

% --- Grafiklerdeki bilgi kutusu değerleri ------------------------------------
G(local_GI(G, 'oruntu', 'SUM', 'Az')).Deger = O.Sum_HPBWaz_meas;
G(local_GI(G, 'oruntu', 'SUM', 'El')).Deger = O.Sum_HPBWel_meas;
G(local_GI(G, 'oruntu', 'SLB', 'Az')).Deger = O.SLB_TdBBWaz_meas;
G(local_GI(G, 'oruntu', 'SLB', 'El')).Deger = O.SLB_TdBBWel_meas;
cpAlan = struct('SUM', 'Sum_Cross_pol_meas', 'DIFF1', 'Diff1_Cross_pol_meas', ...
    'DIFF2', 'Diff2_Cross_pol_meas', 'SLB', 'SLB_Cross_pol_meas', 'SGH', 'SGH_Cross_pol_meas');
for i = find(strcmp({G.Tur}, 'capraz'))
    G(i).Deger = O.(cpAlan.(G(i).Port));
end

if ~isempty(devrikler)
    uyarilar{end+1} = sprintf(['%d .mat dosyası eski okuma programının düzenindeydi ' ...
        '(satır = Az, sütun = El) ve analiz için otomatik olarak transpoze edildi: %s'], ...
        numel(devrikler), strjoin(devrikler, ', '));
end
ilerlemeFcn(1, 'Hesaplama tamamlandı.');
R = local_SonucOlustur(K, O, G, uyarilar);
end

% =========================================================================
function K = local_Sabitler()
% SABİT DEĞERLER - AKBABA_Sonuc_Analiz_orjinal.m'deki değerler.
% Değiştirmek için yalnızca bu fonksiyonu düzenlemek yeterlidir; arayüzdeki
% bilgi alanı, sonuç tablosu ve rapor buradan beslenir.

% ---- Frekanslar (dosya adlarındaki yazımla aynı sırada) ----------------------
K.FrekansMetin = {'34.4', '34.7', '35', '35.3', '35.6'};
K.Frekans_GHz  = [34.4 34.7 35.0 35.3 35.6];
K.Frekans_MHz  = 34400:300:35600;           % SGH kazancı için (orijinal: xq)

% ---- Portlar (dosya adlarındaki yazımla) ------------------------------------
K.Portlar = {'SUM', 'DIFF1', 'DIFF2', 'SLB', 'SGH'};

% ---- SGH referans anten kazanç tablosu [MHz  dBi] ----------------------------
K.SghKazancTablosu = [
    18000 12.1;  19000 12.8;  20000 13.0;  21000 12.9;  22000 12.9;
    23000 13.8;  24000 14.1;  25000 14.0;  26000 14.2;  27000 14.6;
    28000 14.7;  29000 14.4;  30000 14.2;  31000 14.1;  32000 14.6;
    33000 14.6;  34000 14.5;  35000 14.2;  36000 14.3;  37000 14.5;
    38000 14.3;  39000 14.0;  40000 14.8];

% ---- Analiz ızgaraları (açılar 0..180 gösteriminde; 90 = ızgara merkezi) ------
K.CPPencere   = 87:0.5:93;      % cross-pol ve maks. seviye penceresi (derece)
K.HPBWAralik  = [80 100];       % SUM -3 dB hüzme genişliği ızgarası: 80:0.01:100
K.HPBWAdim    = 0.01;
K.SLBAralik   = [0 180];        % SLB -10 dB hüzme genişliği ızgarası: 0:0.01:180
K.SLBAdim     = 0.01;
K.HPBWSeviye  = 3;              % dB
K.SLBSeviye   = 10;             % dB
K.BWTolerans  = 0.01;           % FindBW toleransı (dB); çözünürlük = ızgara adımı
K.SLBTamTarama = false;         % true: SLB tepe noktası için ince ızgarayı baştan
                                % sona tara (yalnızca doğrulama; daha yavaş)

% ---- Testler ------------------------------------------------------------------
% Alan       : R.Olcum alan adı (orijinal koddaki değişken adı)
% Baslik     : rapordaki değer sütunu başlığı
% LimitBaslik: rapordaki limit sütunu başlığı
% GuiAd      : arayüz tablosundaki parametre adı
% Limit/Kosul: GEÇTİ koşulu ('>=' veya '<='); Kosul boşsa yalnızca bilgi
% Kapsam     : 'frekans' -> her frekans ayrı değerlendirilir
%              'ortalama' -> 5 frekansın ortalaması değerlendirilir
T = {
 % Alan                    Baslik                       LimitBaslik          GuiAd                              Limit  Kosul  Kapsam
 'Sum_Cross_pol_meas',     'Sum_Cross_Pol(dB)',         'Alt Limit(dB)',     'SUM Cross-pol (dB)',              19,    '>=',  'frekans'
 'Diff1_Cross_pol_meas',   'Diff1_Cross_Pol(dB)',       'Alt Limit(dB)',     'DIFF1 Cross-pol (dB)',            8.3,   '>=',  'frekans'
 'Diff2_Cross_pol_meas',   'Diff2_Cross_Pol(dB)',       'Alt Limit(dB)',     'DIFF2 Cross-pol (dB)',            10.4,  '>=',  'frekans'
 'SGH_Cross_pol_meas',     'SGH_Cross_Pol(dB)',         'Limit',             'SGH Cross-pol (dB)',              NaN,   '',    'frekans'
 'SLB_Cross_pol_meas',     'SLB_Cross_Pol(dB)',         'Limit',             'SLB Cross-pol (dB)',              NaN,   '',    'frekans'
 'Sum_SLL_meas',           'Sum_SLL(dB)',               'Üst Limit(dB)',     'SUM SLL (dB)',                    -13,   '<=',  'ortalama'
 'SGH_SLL_meas',           'SGH_SLL(dB)',               'Limit',             'SGH SLL (dB)',                    NaN,   '',    'ortalama'
 'Sum_HPBWaz_meas',        'Sum_HPBW_Az(Derece)',       'Üst Limit(Derece)', 'SUM HPBW Azimut (°)',             5.3,   '<=',  'frekans'
 'Sum_HPBWel_meas',        'Sum_HPBW_El(Derece)',       'Üst Limit(Derece)', 'SUM HPBW Elevasyon (°)',          5.3,   '<=',  'frekans'
 'SLB_TdBBWaz_meas',       'SLB_10dB_BW_Az(Derece)',    'Alt Limit(Derece)', 'SLB -10 dB Genişlik Az (°)',      55,    '>=',  'frekans'
 'SLB_TdBBWel_meas',       'SLB_10dB_BW_El(Derece)',    'Alt Limit(Derece)', 'SLB -10 dB Genişlik El (°)',      55,    '>=',  'frekans'
 'SumGain',                'Sum_Kazanç(dB)',            'Alt Limit(dB)',     'SUM Kazanç (dB)',                 26,    '>=',  'frekans'
 'Diff1Gain',              'Diff1_Kazanç(dB)',          'Alt Limit(dB)',     'DIFF1 Kazanç (dB)',               20,    '>=',  'frekans'
 'Diff2Gain',              'Diff2_Kazanç(dB)',          'Alt Limit(dB)',     'DIFF2 Kazanç (dB)',               20,    '>=',  'frekans'
 'SLBGain',                'SLB_Kazanç(dB)',            'Alt Limit(dB)',     'SLB Kazanç (dB)',                 10.5,  '>=',  'frekans'
 };
K.Test = cell2struct(T, {'Alan', 'Baslik', 'LimitBaslik', 'GuiAd', 'Limit', 'Kosul', 'Kapsam'}, 2);
for i = 1:numel(K.Test)
    switch K.Test(i).Kosul
        case '>=', K.Test(i).KosulMetni = '≥';
        case '<=', K.Test(i).KosulMetni = '≤';
        otherwise, K.Test(i).KosulMetni = '';
    end
end
end

% =========================================================================
function R = local_SonucOlustur(K, O, G, uyarilar)
nF = numel(K.Frekans_GHz);
R.Sabitler    = K;
R.Frekans_GHz = K.Frekans_GHz;
R.Olcum       = O;
R.Grafik      = G;
R.Uyarilar    = uyarilar;
R.Bos         = isempty(O);

T = K.Test;
for i = 1:numel(T)
    T(i).Frekans_GHz = K.Frekans_GHz;
    T(i).Bilgi = isempty(T(i).Kosul);
    if R.Bos
        T(i).Deger = nan(1, nF);
    else
        T(i).Deger = O.(T(i).Alan);
    end
    T(i).Ortalama = mean(T(i).Deger);
    if T(i).Bilgi || R.Bos
        T(i).Gecti = [];
    elseif strcmp(T(i).Kapsam, 'ortalama')
        T(i).Gecti = local_Karsilastir(T(i).Ortalama, T(i).Kosul, T(i).Limit);
    else
        T(i).Gecti = local_Karsilastir(T(i).Deger, T(i).Kosul, T(i).Limit);
    end
end
R.Testler = T;

if R.Bos
    R.GenelSonuc = false;
else
    limitli = T(~[T.Bilgi]);
    R.GenelSonuc = all(arrayfun(@(t) all(t.Gecti), limitli));
end
end

% =========================================================================
function g = local_Karsilastir(deger, kosul, limit)
switch kosul
    case '>=', g = deger >= limit;
    case '<=', g = deger <= limit;
    otherwise, error('AKBABA:Kosul', 'Bilinmeyen koşul: %s', kosul);
end
end

% =========================================================================
function G = local_BosGrafik(K)
% Grafik tanımları; sıra, arayüzdeki grafik listesinin sırasıdır. Grafikler
% yalnızca görüntüleme içindir, ölçüm sonuçlarını etkilemez.
%
%   Tur 'oruntu' (Roll0 kesitleri):
%     SUM, SLB    : orijinal analizdeki kesitler (kendi tepe noktasından
%                   geçer, açı tepe noktasına göre, tepe değerine normalize)
%     DIFF1, DIFF2: aynı frekanstaki SUM tepe noktasından geçen kesitler
%                   (açı SUM tepe noktasına göre)
%   Tur 'capraz' (Roll0 düz, Roll90 kesikli çizgi):
%     ızgara merkezinden (Az = El = 0°) geçen kesitler; gölgeli alan
%     cross-pol penceresi (CPPencere), kutudaki değerler hesaplanan cross-pol
%
%   DIFF ve 'capraz' grafiklerinde 0 dB = portun Roll0 verisinin RefAralik
%   bölgesindeki en yüksek değeri (SUM/DIFF: HPBWAralik, SLB/SGH: SLBAralik).
nF   = numel(K.Frekans_GHz);
dar  = K.HPBWAralik;                    % 80..100 -> ±10°
genis = K.SLBAralik;                    % 0..180  -> tüm ızgara
aHP  = K.HPBWIzgara - 90;
aSLB = K.SLBIzgara - 90;
yon  = {'Az', 'Azimut', 'El'; 'El', 'Elevasyon', 'Az'};
pencere = [K.CPPencere(1), K.CPPencere(end)] - 90;

G = local_GrafikTanimi('', '', '', '', '', [], nF, '', NaN, [0 1], [], '', [], [0 0], '');
G = G([]);

% Örüntü grafikleri
for port = {'SUM', 'DIFF1', 'DIFF2', 'SLB'}
    p = port{1};
    for y = 1:2
        if strcmp(p, 'SLB')
            aci = aSLB;  xt = -90:30:90;  sev = -K.SLBSeviye;  dAd = '-10 dB BW (°)';  ref = genis;
        else
            aci = aHP;   xt = -10:2:10;   sev = -K.HPBWSeviye; dAd = 'HPBW (°)';       ref = dar;
        end
        if strncmp(p, 'DIFF', 4)
            baslik = sprintf('%s %s Örüntüsü (SUM tepe noktasından geçen kesit)', p, yon{y, 2});
            xEt  = sprintf('%s - SUM tepe noktasına göre (Derece)', yon{y, 2});
            sev  = NaN;
            dAd  = '';
            notu = sprintf('0 dB: %s maks. seviyesi (±%g°)', p, (dar(2) - dar(1)) / 2);
        else
            baslik = sprintf('%s %s Örüntüsü', p, yon{y, 2});
            xEt  = sprintf('%s - tepe noktasına göre (Derece)', yon{y, 2});
            notu = '';
        end
        G(end+1) = local_GrafikTanimi(sprintf('%s – %s Örüntüsü', p, yon{y, 2}), baslik, ...
            'oruntu', p, yon{y, 1}, aci, nF, dAd, sev, aci([1 end]), xt, xEt, [], ref, notu); %#ok<AGROW>
    end
end

% Roll0 / Roll90 grafikleri
for port = {'SUM', 'DIFF1', 'DIFF2', 'SLB', 'SGH'}
    p = port{1};
    if any(strcmp(p, {'SLB', 'SGH'}))
        xl = [-90 90];  xt = -90:30:90;  ref = genis;
    else
        xl = [-20 20];  xt = -20:5:20;   ref = dar;
    end
    for y = 1:2
        G(end+1) = local_GrafikTanimi(sprintf('%s – %s Roll0 / Roll90', p, yon{y, 2}), ...
            sprintf('%s %s Kesiti (%s = 0°): Roll0 / Roll90', p, yon{y, 2}, yon{y, 3}), ...
            'capraz', p, yon{y, 1}, zeros(1, 0), nF, 'Cross-pol (dB)', NaN, xl, xt, ...
            sprintf('%s (Derece)   —   düz: Roll0,  kesikli: Roll90,  gölgeli alan: cross-pol penceresi', ...
                    yon{y, 2}), pencere, ref, ''); %#ok<AGROW>
    end
end
end

% =========================================================================
function g = local_GrafikTanimi(secenek, baslik, tur, port, kesit, aci, nF, degerAdi, ...
    seviye, xLim, xTick, xEtiket, pencere, refAralik, notu)
g = struct();
g.SecenekAdi = secenek;         % arayüzdeki grafik listesinde görünen ad
g.Baslik     = baslik;          % ayrı penceredeki başlık
g.Tur        = tur;             % 'oruntu' | 'capraz'
g.Port       = port;
g.Kesit      = kesit;           % 'Az' | 'El'
g.Aci        = aci;             % 1 x n (derece)
g.Egri       = nan(nF, numel(aci));     % Roll0 (normalize, dB)
if strcmp(tur, 'capraz')
    g.Egri2  = nan(nF, numel(aci));     % Roll90 (aynı normalizasyon)
else
    g.Egri2  = [];
end
g.Deger      = nan(1, nF);      % bilgi kutusundaki değerler (genişlik / cross-pol)
g.DegerAdi   = degerAdi;        % '' ise kutuda değer yok
g.Not        = notu;            % kutudaki açıklama satırı ('' ise yok)
g.Seviye     = seviye;          % kesikli seviye çizgisi (dB), NaN ise yok
g.XLim       = xLim;
g.XTick      = xTick;
g.XEtiket    = xEtiket;
g.Pencere    = pencere;         % gölgeli açı aralığı ([] ise yok)
g.RefAralik  = refAralik;       % normalizasyon bölgesi (0..180 gösterimi)
end

% =========================================================================
function i = local_GI(G, tur, port, kesit)
% Grafik tanımının sırası
i = find(strcmp({G.Tur}, tur) & strcmp({G.Port}, port) & strcmp({G.Kesit}, kesit), 1);
end

% =========================================================================
function ref = local_RefSeviye(S, aralik)
% Roll0 verisinin [aralik(1), aralik(2)] x [aralik(1), aralik(2)] bölgesindeki
% en yüksek değeri (grafik normalizasyonu için)
tol = 1e-9;
az = S.Az_ang(1, :);
el = S.El_ang(:, 1);
ia = az >= aralik(1) - tol & az <= aralik(2) + tol;
ie = el >= aralik(1) - tol & el <= aralik(2) + tol;
if all(ia) && all(ie)
    ref = max(S.Roll0_Pattern_genlik(:));
else
    B = S.Roll0_Pattern_genlik(ie, ia);
    ref = max(B(:));
end
if isempty(ref) || isnan(ref)
    ref = max(S.Roll0_Pattern_genlik(:));
end
end

% =========================================================================
function v = local_Kesit(P, eksen, boyut)
% P'nin eksen = 90 derecedeki kesiti; boyut 1: satır (P(j, :)), 2: sütun
% (P(:, j)). 90 bir ızgara noktası değilse komşu iki kesit arasında doğrusal
% interpolasyon yapılır.
[d, j] = min(abs(eksen - 90));
if d < 1e-9                                 % 90 bir ızgara noktası (olağan durum)
    if boyut == 1
        v = P(j, :);
    else
        v = P(:, j);
    end
    return;
end
j1 = find(eksen < 90, 1, 'last');
j2 = j1 + 1;
w  = (90 - eksen(j1)) / (eksen(j2) - eksen(j1));
if boyut == 1
    v = (1 - w) * P(j1, :) + w * P(j2, :);
else
    v = (1 - w) * P(:, j1) + w * P(:, j2);
end
end

% =========================================================================
function G = local_FarkKesitEkle(G, S, port, k, sumTepe)
% DIFF1/DIFF2 Roll0 kesitleri: aynı frekanstaki SUM tepe noktasından
% (sumTepe = [Az El], 0..180 gösterimi) geçen Azimut ve Elevasyon kesitleri
iAz = local_GI(G, 'oruntu', port, 'Az');
iEl = local_GI(G, 'oruntu', port, 'El');
ref = local_RefSeviye(S, G(iAz).RefAralik);
aci = G(iAz).Aci;
bir = ones(size(aci));
kesitAz = interp2(S.Az_ang, S.El_ang, S.Roll0_Pattern_genlik, sumTepe(1) + aci, sumTepe(2) * bir);
kesitEl = interp2(S.Az_ang, S.El_ang, S.Roll0_Pattern_genlik, sumTepe(1) * bir, sumTepe(2) + aci);
G(iAz).Egri(k, :) = kesitAz(:).' - ref;
G(iEl).Egri(k, :) = kesitEl(:).' - ref;
end

% =========================================================================
function G = local_CaprazKesitEkle(G, S, port, k)
% Roll0 ve Roll90 kesitleri: ızgara merkezinden (Az = El = 90, yani 0°)
% geçen Azimut ve Elevasyon kesitleri. Açılar verinin kendi ızgarasındadır.
az = S.Az_ang(1, :);
el = S.El_ang(:, 1).';
ref = local_RefSeviye(S, G(local_GI(G, 'capraz', port, 'Az')).RefAralik);
for y = {'Az', 'El'}
    i = local_GI(G, 'capraz', port, y{1});
    if strcmp(y{1}, 'Az')                       % El = 90 satırı
        aci = az - 90;
        k0  = local_Kesit(S.Roll0_Pattern_genlik,  el, 1);
        k90 = local_Kesit(S.Roll90_Pattern_genlik, el, 1);
    else                                        % Az = 90 sütunu
        aci = el - 90;
        k0  = local_Kesit(S.Roll0_Pattern_genlik,  az, 2);
        k90 = local_Kesit(S.Roll90_Pattern_genlik, az, 2);
    end
    k0  = k0(:).' - ref;
    k90 = k90(:).' - ref;
    if isempty(G(i).Aci)                        % ilk frekans: açı ekseni
        G(i).Aci   = aci;
        G(i).Egri  = nan(size(G(i).Egri, 1), numel(aci));
        G(i).Egri2 = G(i).Egri;
    end
    if ~isequal(size(aci), size(G(i).Aci)) || any(abs(aci - G(i).Aci) > 1e-9)
        % Bu frekansın açı ızgarası farklı: ilk frekansın ızgarasına aktar
        k0  = interp1(aci, k0,  G(i).Aci);
        k90 = interp1(aci, k90, G(i).Aci);
    end
    G(i).Egri(k, :)  = k0;
    G(i).Egri2(k, :) = k90;
end
end

% =========================================================================
function local_BagimlilikKontrol()
if isempty(which('FindBW')) || isempty(which('findpeaks2D'))
    error('AKBABA:FonksiyonYok', ...
        ['FindBW.m ve/veya findpeaks2D.m bulunamadı. Bu dosyalar arayüz ile ' ...
         'aynı klasörde (veya MATLAB yolunda) olmalıdır.']);
end
end

% =========================================================================
function local_DosyaListesiKontrol(D, K)
for p = 1:numel(K.Portlar)
    port = K.Portlar{p};
    if ~isfield(D, port) || numel(D.(port)) ~= numel(K.Frekans_GHz)
        error('AKBABA:DosyaListesi', ...
            '%s portu için %d frekansın .mat dosya yolları verilmelidir.', ...
            port, numel(K.Frekans_GHz));
    end
end
end

% =========================================================================
function [S, devrikler] = local_MatYukle(dosya, port, fm, devrikler)
% .mat dosyasını yükler; eski düzendeki (satır = Az) matrisleri transpoze eder
if ~exist(dosya, 'file')
    error('AKBABA:MatYok', '%s %s GHz .mat dosyası bulunamadı:\n%s', port, fm, dosya);
end
S = load(dosya);
gerekli = {'Az_ang', 'El_ang', 'Roll0_Pattern_genlik', 'Roll90_Pattern_genlik'};
for i = 1:numel(gerekli)
    if ~isfield(S, gerekli{i})
        error('AKBABA:MatDegiskenYok', ...
            '%s %s GHz .mat dosyasında "%s" değişkeni yok:\n%s', port, fm, gerekli{i}, dosya);
    end
end
boyut = size(S.Az_ang);
if ~isequal(size(S.El_ang), boyut) || ~isequal(size(S.Roll0_Pattern_genlik), boyut) || ...
        ~isequal(size(S.Roll90_Pattern_genlik), boyut)
    error('AKBABA:MatBoyut', ...
        '%s %s GHz .mat dosyasındaki matrislerin boyutları birbirini tutmuyor:\n%s', ...
        port, fm, dosya);
end

if ~(isfield(S, 'EksenDuzeni') && strcmp(S.EksenDuzeni, 'El_Az'))
    % Eski okuma_dual_pol_180derece.m çıktısı: satır = Az, sütun = El
    S.Roll0_Pattern_genlik  = S.Roll0_Pattern_genlik.';
    S.Roll90_Pattern_genlik = S.Roll90_Pattern_genlik.';
    devrikler{end+1} = sprintf('%s %s GHz', port, fm);
end

% Izgara: meshgrid biçimi ve analiz pencerelerini kapsama
az = S.Az_ang(1, :);
el = S.El_ang(:, 1).';
if any(diff(az) <= 0) || any(diff(el) <= 0) || any(any(S.Az_ang ~= az)) || ...
        any(any(S.El_ang ~= el.'))
    error('AKBABA:MatIzgara', ...
        '%s %s GHz .mat dosyasındaki Az_ang/El_ang meshgrid biçiminde değil:\n%s', ...
        port, fm, dosya);
end
if az(1) > 80 || az(end) < 100 || el(1) > 80 || el(end) < 100
    error('AKBABA:MatIzgara', ...
        '%s %s GHz .mat dosyasının açı ızgarası analiz penceresini (80..100) kapsamıyor:\n%s', ...
        port, fm, dosya);
end
end

% =========================================================================
function [cp, maksSeviye] = local_CrossPol(S, Az_ang1, El_ang1)
% Orijinal: Pattern_genlikRoll0/Roll90 = interp2(..., Az_ang1, El_ang1)
%           X_Cross_pol_meas = mean(Roll0(:) - Roll90(:)),  maxXlevel = max(max(Roll0))
P0  = interp2(S.Az_ang, S.El_ang, S.Roll0_Pattern_genlik,  Az_ang1, El_ang1);
P90 = interp2(S.Az_ang, S.El_ang, S.Roll90_Pattern_genlik, Az_ang1, El_ang1);
cp = mean(P0(:) - P90(:));
maksSeviye = max(max(P0));
end

% =========================================================================
function SLL = local_SLL(S)
[~, ~, ~, SLL] = findpeaks2D(S.Roll0_Pattern_genlik, S.Az_ang, S.El_ang);
end

% =========================================================================
function [bwAz, bwEl, kesitAz, kesitEl, tepe] = local_SumHPBW(S, Az_ang_interp, El_ang_interp, ...
    Az_ang2, El_ang2, K)
% Orijinal koddaki SUM -3 dB hüzme genişliği hesabının aynısı.
% tepe = [Az El] tepe noktası (0..180 gösterimi; DIFF grafikleri için)
PatternHPBW = interp2(S.Az_ang, S.El_ang, S.Roll0_Pattern_genlik, Az_ang_interp, El_ang_interp);
[C1, I1] = max(PatternHPBW);
[~, I2] = max(C1);
Az_ang0 = Az_ang_interp(I1(I2), I2);
El_ang0 = El_ang_interp(I1(I2), I2);
tepe = [Az_ang0, El_ang0];
Az_ang_interp_new = Az_ang2 + (90 - Az_ang0);
El_ang_interp_new = El_ang2 + (90 - El_ang0);
kesitAz = interp2(Az_ang_interp_new, El_ang_interp_new, PatternHPBW, Az_ang2, 90);
kesitEl = interp2(Az_ang_interp_new, El_ang_interp_new, PatternHPBW, 90, El_ang2);
bwAz = FindBW(kesitAz, K.HPBWSeviye, K.BWTolerans, K.HPBWAdim);
bwEl = FindBW(kesitEl, K.HPBWSeviye, K.BWTolerans, K.HPBWAdim);
kesitAz = kesitAz(:).' - max(kesitAz);
kesitEl = kesitEl(:).' - max(kesitEl);
end

% =========================================================================
function [bwAz, bwEl, kesitAz, kesitEl] = local_SLBGenislik(S, K)
% Orijinal kod (SLB bölümü):
%   PatternTdBBW = interp2(..., meshgrid(0:0.01:180))      -> 18001 x 18001
%   tepe noktası = PatternTdBBW'nin (sütun öncelikli) ilk en büyük noktası
%   kesitler     = tepe noktası 90 dereceye kaydırılmış ızgarada Az = 90 ve
%                  El = 90 kesitleri, FindBW(..., 10, 0.01, 0.01)
% 18001 x 18001 ızgara için her biri ~2,6 GB olan üç matris gerekir. Doğrusal
% interpolasyonda bir hücredeki değerler hücrenin köşe değerlerini aşamaz; bu
% yüzden ince ızgaranın en büyük değeri, en büyük değerli veri noktalarına
% komşu hücrelerde bulunur. Burada aynı ince ızgara yalnızca:
%   (1) en büyük değerli veri noktalarının çevresinde (tepe noktası için)
%   (2) tepe noktasından geçen 3 satır ve 3 sütunda (kesitler için)
% hesaplanır. Bu noktalardaki değerler orijinal ızgaradaki değerlerle aynıdır;
% tepe noktası, kesitler ve genişlikler de aynı olur. Tepe noktası bu yolla
% kesin olarak belirlenemezse (çok yakın ikinci bir tepe varsa) ince ızgara
% bloklar halinde baştan sona taranır (orijinalle aynı seçim, daha yavaş).
g = K.SLBIzgara;
X = S.Az_ang;
Y = S.El_ang;
P = S.Roll0_Pattern_genlik;
az = X(1, :);
el = Y(:, 1).';
n = numel(g);

% (1) Tepe noktası --------------------------------------------------------
M = max(P(:));
[rr, cc] = find(P == M);                          % en büyük değerli veri noktaları
m = ceil(max([az(2) - az(1), el(2) - el(1)]) / K.SLBAdim - 1e-9) + 1;  % yama yarı genişliği
enIyi = [-Inf, Inf, Inf];                         % [değer, ince sütun, ince satır]
for i = 1:numel(rr)
    [~, jc] = min(abs(g - az(cc(i))));
    [~, jr] = min(abs(g - el(rr(i))));
    sut = max(1, jc - m):min(n, jc + m);
    sat = max(1, jr - m):min(n, jr + m);
    [Xq, Yq] = meshgrid(g(sut), g(sat));
    enIyi = local_IlkEnBuyuk(interp2(X, Y, P, Xq, Yq), sut, sat, enIyi);
end
% Yamaların dışındaki ince ızgara noktaları, köşelerinde en büyük değerli veri
% noktası bulunmayan hücrelerdedir; değerleri ikinci en büyük veri değerini
% (M2) aşamaz. Yamalarda bulunan değer M2'den büyükse seçim kesindir.
M2 = max(P(P < M));
if K.SLBTamTarama || (~isempty(M2) && ~(enIyi(1) - M2 > 1e-9 * max(1, abs(M))))
    enIyi = [-Inf, Inf, Inf];
    blok = 500;                                   % sütun / blok
    for j0 = 1:blok:n
        sut = j0:min(n, j0 + blok - 1);
        [Xq, Yq] = meshgrid(g(sut), g);
        enIyi = local_IlkEnBuyuk(interp2(X, Y, P, Xq, Yq), sut, 1:n, enIyi);
    end
end
jAz = enIyi(2);
jEl = enIyi(3);
Az_ang0 = g(jAz);
El_ang0 = g(jEl);

% (2) Kesitler: orijinaldeki kaydırmalı interpolasyonun aynısı, ince
%     ızgaranın yalnızca tepe noktasından geçen 3 satırı / 3 sütunu ile
Az_ang_interp_new = g + (90 - Az_ang0);
El_ang_interp_new = g + (90 - El_ang0);
sat = max(1, jEl - 1):min(n, jEl + 1);
sut = max(1, jAz - 1):min(n, jAz + 1);
[Xs, Ys] = meshgrid(g, g(sat));
Serit = interp2(X, Y, P, Xs, Ys);                % = PatternTdBBW(sat, :)
kesitAz = interp2(Az_ang_interp_new, El_ang_interp_new(sat), Serit, g, 90);
[Xs, Ys] = meshgrid(g(sut), g);
Serit = interp2(X, Y, P, Xs, Ys);                % = PatternTdBBW(:, sut)
kesitEl = interp2(Az_ang_interp_new(sut), El_ang_interp_new, Serit, 90, g);

bwAz = FindBW(kesitAz, K.SLBSeviye, K.BWTolerans, K.SLBAdim);
bwEl = FindBW(kesitEl, K.SLBSeviye, K.BWTolerans, K.SLBAdim);
kesitAz = kesitAz(:).' - max(kesitAz);
kesitEl = kesitEl(:).' - max(kesitEl);
end

% =========================================================================
function enIyi = local_IlkEnBuyuk(Q, sut, sat, enIyi)
% Q = ince ızgaranın (sat, sut) bölümü. Orijinaldeki [C1,I1]=max(Q);
% [~,I2]=max(C1) seçimini (sütun öncelikli ilk en büyük) bölümler arasında
% sürdürür. enIyi = [değer, ince sütun, ince satır]
[C1, I1] = max(Q);
[deger, I2] = max(C1);
if isnan(deger)
    return;
end
aday = [deger, sut(I2), sat(I1(I2))];
if aday(1) > enIyi(1) || (aday(1) == enIyi(1) && ...
        (aday(2) < enIyi(2) || (aday(2) == enIyi(2) && aday(3) < enIyi(3))))
    enIyi = aday;
end
end

function S = AKBABA_NSIOku(txtDosyasi, matDosyasi, ilerlemeFcn)
%AKBABA_NSIOKU NSI2000 çift polarizasyonlu far-field metin dosyasını okur.
%
%   S = AKBABA_NSIOku(TXTDOSYASI) NSI2000 programının dışa aktardığı far-field
%   metin dosyasını (1801 x 1801 ızgara, iki polarizasyon, ~6,5 milyon satır)
%   TEK GEÇİŞTE okur. Dosyadaki birinci veri bloğu (P-pol) Roll0, ikinci
%   veri bloğu (X-pol) Roll90 matrislerine yerleştirilir.
%
%   S = AKBABA_NSIOku(TXTDOSYASI, MATDOSYASI) sonucu ayrıca MATDOSYASI'na
%   kaydeder. Değişken adları ve boyutları okuma_dual_pol_180derece.m ile
%   aynıdır; yalnızca EksenDuzeni ve NSI_Bilgi değişkenleri eklenmiştir.
%
%   S = AKBABA_NSIOku(TXTDOSYASI, MATDOSYASI, ILERLEMEFCN) okuma sırasında
%   ILERLEMEFCN(oran) fonksiyonunu çağırır (oran: 0..1, dosya içi). Bu
%   fonksiyon hata vererek (error) okumayı durdurabilir; dosya kapatılır ve
%   .mat dosyası yazılmaz.
%
%   Çıktı S (ve .mat dosyası) alanları:
%       Az_ang, El_ang          : meshgrid(0:0.1:180, 0:0.1:180)
%       Roll0_Pattern_genlik    : P-pol genlik (dB)      satır = El, sütun = Az
%       Roll0_Pol_Pattern_faz   : P-pol faz (derece)     satır = El, sütun = Az
%       Roll90_Pattern_genlik   : X-pol genlik (dB)      satır = El, sütun = Az
%       Roll90_Pol_Pattern_faz  : X-pol faz (derece)     satır = El, sütun = Az
%       EksenDuzeni             : 'El_Az'  (matris düzeni işareti)
%       NSI_Bilgi               : dosya başlığından okunan bilgiler (frekans,
%                                 ölçüm tarihi, Hpeak/Vpeak, ızgara, kaynak .nsi)
%
%   MATRİS DÜZENİ: Eski okuma_dual_pol_180derece.m matrisleri satır = Az,
%   sütun = El düzeninde kaydediyordu; analiz kodu (meshgrid/interp2) ise
%   satır = El, sütun = Az bekler. Bu fonksiyon matrisleri analiz kodunun
%   beklediği düzende kaydeder. EksenDuzeni değişkeni olmayan (eski) .mat
%   dosyaları AKBABA_OruntuAnaliz tarafından otomatik olarak transpoze edilir.
%
%   DENETİMLER (veri kaybı sessizce oluşamaz):
%       - Başlıktaki ızgara bilgisi (#pts, Start, Stop, Delta) okunur.
%       - Her blokta tam olarak #pts(Az) x #pts(El) satır bulunmalıdır.
%       - Her satırın Az ve El açısı beklenen ızgara sırasıyla karşılaştırılır
%         (Az hızlı, El yavaş değişir). Eksik, fazla veya kaymış satır varsa
%         hangi satırda olduğu belirtilerek hata verilir.
%
%   Bkz. AKBABA_MatOlustur, AKBABA_OruntuAnaliz, okuma_dual_pol_180derece

if nargin < 2
    matDosyasi = '';
end
if nargin < 3 || isempty(ilerlemeFcn)
    ilerlemeFcn = @(oran) [];
end
[~, ad, uz] = fileparts(txtDosyasi);
dosyaAdi = [ad uz];

[fid, msj] = fopen(txtDosyasi, 'r');
if fid < 0
    error('AKBABA:DosyaAcilamadi', 'Dosya açılamadı: %s\n(%s)', txtDosyasi, msj);
end
kapat = onCleanup(@() fclose(fid));

% 1) Başlık: ilk "... Data starts on next line:" satırına kadar
[baslik, polEtiketi1] = local_BaslikOku(fid, dosyaAdi);
B = local_BaslikCozumle(baslik, dosyaAdi);
nAz = numel(B.AzAci);
nEl = numel(B.ElAci);
N   = nAz * nEl;

% 2) Birinci veri bloğu (P-pol -> Roll0)
V1 = local_BlokOku(fid, N, '', dosyaAdi, 1, @(o) ilerlemeFcn(0.48 * o));

% 3) İkinci veri bloğu (X-pol -> Roll90)
[ilkSatir, polEtiketi2] = local_IkinciBlogaGit(fid, dosyaAdi);
V2 = local_BlokOku(fid, N, ilkSatir, dosyaAdi, 2, @(o) ilerlemeFcn(0.48 + 0.48 * o));
clear kapat;                                % dosyayı kapat

% 4) Açı denetimi: Az hızlı (sütun içinde), El yavaş (bloklar arası) değişir
local_AciDenetle(V1, B, dosyaAdi, 1);
local_AciDenetle(V2, B, dosyaAdi, 2);

% 5) Matrisler: dosya sırası (Az hızlı) -> reshape(nAz, nEl) = (Az, El)
%    -> transpoze ile (El, Az). Bkz. yardım metnindeki MATRİS DÜZENİ.
S = struct();
[S.Az_ang, S.El_ang] = meshgrid(B.AzIzgara180, B.ElIzgara180);
S.Roll0_Pattern_genlik   = reshape(V1(3, :), nAz, nEl).';
S.Roll0_Pol_Pattern_faz  = reshape(V1(4, :), nAz, nEl).';
clear V1;
S.Roll90_Pattern_genlik  = reshape(V2(3, :), nAz, nEl).';
S.Roll90_Pol_Pattern_faz = reshape(V2(4, :), nAz, nEl).';
clear V2;
S.EksenDuzeni = 'El_Az';

d = dir(txtDosyasi);
I = struct();
I.KaynakDosya     = dosyaAdi;
I.KaynakBoyut     = d.bytes;
I.KaynakTarih     = d.date;
I.KaynakTarihNum  = d.datenum;
I.Frekans_GHz     = B.Frekans_GHz;
I.OlcumTarihi     = B.OlcumTarihi;
I.NSIDosyasi      = B.NSIDosyasi;
I.Hpeak_deg       = B.Hpeak;
I.Vpeak_deg       = B.Vpeak;
I.MaksFarField_dB = B.MaksFarField;
I.AzIzgara        = B.AzIzgara;        % [Start Delta Stop #pts]
I.ElIzgara        = B.ElIzgara;
I.IzgaraBasliktan = B.IzgaraBasliktan;
I.PolEtiketleri   = {polEtiketi1, polEtiketi2};
I.OkumaTarihi     = datestr(now, 'dd.mm.yyyy HH:MM:SS');
I.Okuyan          = 'AKBABA_NSIOku';
S.NSI_Bilgi = I;

if ~isempty(matDosyasi)
    ilerlemeFcn(0.97);
    save(matDosyasi, '-struct', 'S', '-v7');
end
ilerlemeFcn(1);
end

% =========================================================================
function [satirlar, etiket] = local_BaslikOku(fid, dosyaAdi)
% Başlık satırlarını veri işaretine kadar (işaret dahil) okur
satirlar = cell(0, 1);
while true
    s = fgetl(fid);
    if ~ischar(s)
        error('AKBABA:VeriBaslangiciYok', ...
            ['"%s" dosyasında veri başlangıç satırı ("... Data starts on next ' ...
             'line:") bulunamadı. Dosya bir NSI2000 far-field çıktısı olmayabilir.'], ...
            dosyaAdi);
    end
    satirlar{end+1, 1} = s; %#ok<AGROW>
    if local_VeriIsareti(s)
        etiket = local_PolEtiketi(s);
        return;
    end
    if numel(satirlar) >= 2000
        error('AKBABA:VeriBaslangiciYok', ...
            ['"%s" dosyasının ilk 2000 satırında veri başlangıç satırı ' ...
             '("... Data starts on next line:") bulunamadı.'], dosyaAdi);
    end
end
end

% =========================================================================
function tf = local_VeriIsareti(s)
tf = ~isempty(strfind(lower(s), 'data starts on next line')); %#ok<STREMP>
end

% =========================================================================
function etiket = local_PolEtiketi(s)
t = regexp(s, '(\S+)\s+Data starts on next line', 'tokens', 'once', 'ignorecase');
if isempty(t)
    etiket = '';
else
    etiket = t{1};
end
end

% =========================================================================
function B = local_BaslikCozumle(satirlar, dosyaAdi)
% NSI2000 başlığından frekans, ızgara ve bilgi alanlarını çıkarır
B.Frekans_GHz  = NaN;
B.Hpeak        = NaN;
B.Vpeak        = NaN;
B.MaksFarField = NaN;
B.OlcumTarihi  = '';
B.NSIDosyasi   = '';

for i = 1:numel(satirlar)
    s = satirlar{i};
    t = regexp(s, 'Hpeak at:\s*([-+\d.eE]+).*Vpeak at:\s*([-+\d.eE]+)', 'tokens', 'once');
    if ~isempty(t)
        B.Hpeak = str2double(t{1});
        B.Vpeak = str2double(t{2});
    end
    t = regexp(s, 'Max far-field \(global\)\s*=\s*([-+\d.eE]+)', 'tokens', 'once');
    if ~isempty(t)
        B.MaksFarField = str2double(t{1});
    end
    t = regexp(s, 'Measurement date/time:\s*([^,]*)', 'tokens', 'once');
    if ~isempty(t) && isempty(B.OlcumTarihi)
        B.OlcumTarihi = strtrim(t{1});
    end
    t = regexp(s, 'Filename:\s*(.*)$', 'tokens', 'once');
    if ~isempty(t) && isempty(B.NSIDosyasi)
        B.NSIDosyasi = strtrim(t{1});
    end
end

% Frekans: "Beam  Frequency ..." tablosundaki ilk ışın satırı
%   3       35.0000000  GHz  Y-axis  X-axis  Dual-pol
iBeam = find(~cellfun(@isempty, regexp(satirlar, '^\s*Beam\s+Frequency', 'once')), 1);
if ~isempty(iBeam)
    for i = iBeam+1:min(iBeam+5, numel(satirlar))
        t = regexp(satirlar{i}, '^\s*\d+\s+([-+\d.eE]+)\s*(GHz|MHz)', 'tokens', 'once', 'ignorecase');
        if ~isempty(t)
            B.Frekans_GHz = str2double(t{1});
            if strcmpi(t{2}, 'MHz')
                B.Frekans_GHz = B.Frekans_GHz / 1000;
            end
            break;
        end
    end
end

% Izgara: "Far-field display setup" altındaki "Azimuth (deg)" ve
% "Elevation (deg)" satırlarını izleyen iki satır
varsayilan = [-90 0.1 90 1801];          % [Start Delta Stop #pts]
[B.AzIzgara, azTamam] = local_IzgaraBul(satirlar, '^\s*Azimuth \(deg\)', varsayilan);
[B.ElIzgara, elTamam] = local_IzgaraBul(satirlar, '^\s*Elevation \(deg\)', varsayilan);
B.IzgaraBasliktan = azTamam && elTamam;

[B.AzAci, B.AzIzgara180] = local_AciVektoru(B.AzIzgara, 'Az', dosyaAdi);
[B.ElAci, B.ElIzgara180] = local_AciVektoru(B.ElIzgara, 'El', dosyaAdi);
end

% =========================================================================
function [g, tamam] = local_IzgaraBul(satirlar, desen, varsayilan)
g = varsayilan;
tamam = false;
i = find(~cellfun(@isempty, regexp(satirlar, desen, 'once')), 1);
if isempty(i) || i + 2 > numel(satirlar)
    return;
end
n = regexp(satirlar{i+1}, '#pts\s*=\s*(\d+)', 'tokens', 'once');
t = regexp(satirlar{i+2}, ['Start\s*=\s*([-+\d.eE]+).*Stop\s*=\s*([-+\d.eE]+)' ...
                           '.*Delta\s*=\s*([-+\d.eE]+)'], 'tokens', 'once');
if isempty(n) || isempty(t)
    return;
end
g = [str2double(t{1}), str2double(t{3}), str2double(t{2}), str2double(n{1})];
tamam = all(isfinite(g)) && g(2) > 0 && g(4) >= 2;
if ~tamam
    g = varsayilan;
end
end

% =========================================================================
function [aci, aci180] = local_AciVektoru(g, ad, dosyaAdi)
% g = [Start Delta Stop #pts]. aci: NSI açıları (-90..90); aci180: analiz
% kodundaki 0..180 gösterimi. Standart ızgarada aci180 = 0:0.1:180 olur
% (orijinal kodla bit düzeyinde aynı değerler).
aci    = g(1):g(2):g(3);
aci180 = (g(1) + 90):g(2):(g(3) + 90);
if numel(aci) ~= g(4) || numel(aci180) ~= g(4)
    error('AKBABA:IzgaraBasligi', ...
        ['"%s" dosyasının başlığındaki %s ızgarası tutarsız: Start = %g, ' ...
         'Delta = %g, Stop = %g, #pts = %d.'], dosyaAdi, ad, g(1), g(2), g(3), g(4));
end
end

% =========================================================================
function V = local_BlokOku(fid, N, ilkSatir, dosyaAdi, blokNo, ilerlemeFcn)
% Bir polarizasyon bloğunu okur. V: 4 x N  [Az; El; Genlik; Faz]
% Blok, ilerleme gösterilebilsin diye parçalar halinde okunur (fscanf aynı
% sayıları aynı sırayla okur; parçalı okumanın sonuca etkisi yoktur).
if isempty(ilkSatir)
    ilkSatir = fgetl(fid);
    if ~ischar(ilkSatir)
        error('AKBABA:EksikVeri', '"%s" dosyasının %d. veri bloğu boş.', dosyaAdi, blokNo);
    end
end
ilk = sscanf(ilkSatir, '%f');
nSutun = numel(ilk);
if nSutun < 4
    error('AKBABA:VeriBicimi', ...
        ['"%s" dosyasının %d. veri bloğunun ilk satırı beklenen biçimde değil ' ...
         '(Az El Genlik Faz):\n%s'], dosyaAdi, blokNo, strtrim(ilkSatir));
end
V = zeros(nSutun, N);
V(:, 1) = ilk(:);
parca = 200000;                             % satır / parça
j = 1;                                      % okunmuş son sütun
while j < N
    m = min(parca, N - j);
    [P, say] = fscanf(fid, '%f', [nSutun, m]);
    if say ~= nSutun * m
        error('AKBABA:EksikVeri', ...
            ['"%s" dosyasının %d. veri bloğu eksik veya bozuk.\nBeklenen: %d satır, ' ...
             'okunabilen: yaklaşık %d satır.'], ...
            dosyaAdi, blokNo, N, j + floor(say / nSutun));
    end
    V(:, j+1:j+m) = P;
    j = j + m;
    ilerlemeFcn(j / N);
end
if nSutun > 4
    V = V(1:4, :);
end
end

% =========================================================================
function [ilkSatir, etiket] = local_IkinciBlogaGit(fid, dosyaAdi)
% Birinci bloğun bitiminden sonra ikinci bloğun başlangıcını bulur.
% Önce "... Data starts on next line:" işaretini arar; işaret yoksa ilk
% sayısal satırı ikinci bloğun ilk satırı kabul eder.
ilkSatir = '';
etiket   = '';
for i = 1:100
    s = fgetl(fid);
    if ~ischar(s)
        break;
    end
    if local_VeriIsareti(s)
        etiket = local_PolEtiketi(s);
        return;
    end
    if numel(sscanf(s, '%f')) >= 4
        ilkSatir = s;
        return;
    end
end
error('AKBABA:IkinciBlokYok', ...
    ['"%s" dosyasında ikinci polarizasyon (X-pol / Roll90) bloğu bulunamadı. ' ...
     'Dosya tek polarizasyonlu dışa aktarılmış veya eksik olabilir.'], dosyaAdi);
end

% =========================================================================
function local_AciDenetle(V, B, dosyaAdi, blokNo)
nAz = numel(B.AzAci);
nEl = numel(B.ElAci);
tol = 1e-3;                                 % dosyada açılar 3 ondalıkla yazılır
hata = abs(reshape(V(1, :), nAz, nEl) - B.AzAci(:))   > tol | ...
       abs(reshape(V(2, :), nAz, nEl) - B.ElAci(:).') > tol;
if any(hata(:))
    k = find(hata, 1);
    [iAz, iEl] = ind2sub([nAz nEl], k);
    error('AKBABA:IzgaraHatasi', ...
        ['"%s" dosyasının %d. veri bloğunda açı sırası beklenenden farklı.\n' ...
         'Bloğun %d. satırında Az = %.3f, El = %.3f bekleniyordu; okunan: ' ...
         'Az = %.3f, El = %.3f.\nDosyada eksik/fazla satır olabilir veya ızgara ' ...
         '(%d x %d nokta) başlıktakinden farklı olabilir.'], ...
        dosyaAdi, blokNo, k, B.AzAci(iAz), B.ElAci(iEl), V(1, k), V(2, k), nAz, nEl);
end
end

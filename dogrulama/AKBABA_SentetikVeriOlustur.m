function klasor = AKBABA_SentetikVeriOlustur(anaKlasor, seriNo, adim, secenek)
%AKBABA_SENTETIKVERIOLUSTUR Test amaçlı sentetik NSI2000 far-field dosyaları üretir.
%
%   KLASOR = AKBABA_SentetikVeriOlustur(ANAKLASOR, SERINO, ADIM) ANAKLASOR
%   altında 'SN<SERINO>' klasörünü oluşturur ve içine gerçek ölçüm
%   dosyalarıyla AYNI ADLARDA ve AYNI BİÇİMDE 25 metin dosyası yazar
%   (5 port x 5 frekans). Arayüzü ve analiz zincirini gerçek veri olmadan
%   denemek içindir; örüntüler basit analitik fonksiyonlardır, ölçüm değildir.
%
%   ADIM : açı adımı (derece). 0.1 gerçek dosya boyutudur (dosya başına
%          ~250 MB, toplam ~6,5 GB). Hızlı deneme için 0.5 önerilir
%          (dosya başına ~10 MB). Varsayılan: 0.5
%
%   SECENEK (isteğe bağlı yapı):
%       .Portlar         : üretilecek portlar (varsayılan: 5 portun hepsi)
%       .Frekanslar      : üretilecek frekans metinleri (varsayılan: 5 frekans)
%       .IsaretsizAyrac  : true ise iki blok arasındaki satırlarda
%                          "Data starts on next line" işareti olmaz
%       .StokNo          : dosya adlarındaki stok no (varsayılan AB-7958-0082)
%
%   Örnek:
%       addpath('..');  % arayüz klasörü
%       k = AKBABA_SentetikVeriOlustur(tempdir, 99, 0.5);
%
%   Bkz. AKBABA_Dogrula_Okuma, AKBABA_Dogrula_Analiz

if nargin < 2 || isempty(seriNo),  seriNo = 99;  end
if nargin < 3 || isempty(adim),    adim = 0.5;   end
if nargin < 4,                     secenek = struct(); end
secenek = local_Varsayilan(secenek, 'Portlar', {'SUM', 'DIFF1', 'DIFF2', 'SLB', 'SGH'});
secenek = local_Varsayilan(secenek, 'Frekanslar', {'34.4', '34.7', '35', '35.3', '35.6'});
secenek = local_Varsayilan(secenek, 'IsaretsizAyrac', false);
secenek = local_Varsayilan(secenek, 'StokNo', 'AB-7958-0082');

if isnumeric(seriNo)
    seriNo = sprintf('%d', seriNo);
end
klasor = fullfile(anaKlasor, ['SN' seriNo]);
if ~exist(klasor, 'dir')
    mkdir(klasor);
end

aci = -90:adim:90;
n = numel(aci);
[EL, AZ] = ndgrid(aci, aci);                 % yalnızca örüntü hesabı için
% Dosya sırası: El sabitken Az akar -> (Az, El) düzeninde sütun sütun
AZd = AZ.';  ELd = EL.';                      % (Az, El)
azSutun = AZd(:).';
elSutun = ELd(:).';

for p = 1:numel(secenek.Portlar)
    port = secenek.Portlar{p};
    for k = 1:numel(secenek.Frekanslar)
        fMetin = secenek.Frekanslar{k};
        f = str2double(fMetin);
        [ko, ca] = local_Oruntu(port, f, AZd, ELd);
        dosya = fullfile(klasor, sprintf('AKBABA_%s_%s_Frek%s.txt', secenek.StokNo, port, fMetin));
        fid = fopen(dosya, 'w');
        if fid < 0
            error('AKBABA:SentetikYazilamadi', 'Dosya yazılamadı: %s', dosya);
        end
        temizle = onCleanup(@() fclose(fid));
        local_BaslikYaz(fid, port, f, k, aci, adim, max(ko(:)), seriNo, secenek.StokNo);
        fprintf(fid, '%s\r\n', ['Azimuth(deg)  Elevation(deg)    Amp     Phase    ' ...
            'P-pol Data starts on next line:']);
        faz = mod(37*sind(AZd(:).') + 23*sind(ELd(:).') + 3*f, 360) - 180;
        fprintf(fid, '%9.3f%10.3f%10.3f%10.3f\r\n', [azSutun; elSutun; ko(:).'; faz]);
        if secenek.IsaretsizAyrac
            fprintf(fid, '\r\nX-pol veri blogu\r\n');
        else
            fprintf(fid, '\r\n%s\r\n', ['Azimuth(deg)  Elevation(deg)    Amp     Phase    ' ...
                'X-pol Data starts on next line:']);
        end
        faz = mod(faz + 90, 360) - 180;
        fprintf(fid, '%9.3f%10.3f%10.3f%10.3f\r\n', [azSutun; elSutun; ca(:).'; faz]);
        clear temizle;
    end
end
end

% =========================================================================
function s = local_Varsayilan(s, alan, deger)
if ~isfield(s, alan) || isempty(s.(alan))
    s.(alan) = deger;
end
end

% =========================================================================
function [ko, ca] = local_Oruntu(port, f, AZ, EL)
% Basit analitik örüntüler (dB). ko: eş polarizasyon, ca: çapraz polarizasyon
sincd = @(x) (sin(pi*x) + (x == 0)) ./ (pi*x + (x == 0));
L = 10.5 * f / 35;                           % açıklık (dalga boyu)
taban = -117;
% Tekrarlanabilir küçük "gürültü" (±0.01 dB); rastgele sayı üreteci kullanmaz
tohum = sum(double(port)) + 3.1*f;
gurultu = 0.01 * (2*mod(sin(12.9898*AZ + 78.233*EL + tohum) * 43758.5453, 1) - 1);
switch port
    case 'SUM'
        u = sind(AZ - 0.1);  v = sind(EL + 1.0);
        E = (sincd(L*u) + 0.3*(sincd(L*u - 1) + sincd(L*u + 1))) .* ...
            (sincd(L*v) + 0.3*(sincd(L*v - 1) + sincd(L*v + 1)));
        seviye = -41.5 - 0.9*(f - 34.4);  xpol = 24;
    case 'DIFF1'                              % yükseliş farkı
        u = sind(AZ - 0.1);  v = sind(EL - 0.2);
        E = (sincd(L*u) + 0.3*(sincd(L*u - 1) + sincd(L*u + 1))) .* ...
            (sincd(L*v - 0.7) - sincd(L*v + 0.7));
        seviye = -47 - 0.6*(f - 34.4);  xpol = 13;
    case 'DIFF2'                              % yanca farkı
        u = sind(AZ + 0.1);  v = sind(EL + 1.0);
        E = (sincd(L*u - 0.7) - sincd(L*u + 0.7)) .* ...
            (sincd(L*v) + 0.3*(sincd(L*v - 1) + sincd(L*v + 1)));
        seviye = -47.5 - 0.6*(f - 34.4);  xpol = 14;
    case 'SGH'
        E = 10.^((-12*((AZ - 0.3)/17).^2 - 12*((EL - 1.2)/17).^2) / 20);
        seviye = -53 - 0.5*(f - 34.4);  xpol = 30;
    case 'SLB'
        E = max(cosd(AZ - 1.5), 1e-6).^5.8 .* max(cosd(EL + 0.6), 1e-6).^5.2 .* ...
            (1 + 0.04*cosd(9*AZ));
        seviye = -56.5 + 0.3*(f - 34.4);  xpol = 20;
    otherwise
        error('AKBABA:Port', 'Bilinmeyen port: %s', port);
end
ko = max(20*log10(abs(E) + 1e-6) + seviye + gurultu, taban);
ca = max(ko - xpol - 3*cosd(2*AZ).*cosd(2*EL), taban);
end

% =========================================================================
function local_BaslikYaz(fid, port, f, k, aci, adim, tepe, seriNo, stokNo)
% NSI2000 çıktısındaki başlığın yapısı (satır sayısı ve alanlar aynı)
n = numel(aci);
s = {
 sprintf('Far-field amplitude, Eprincipal: Linear, Tau = 90.000  deg, X-pol at peak = -49.67  dB')
 sprintf('Gain = None  Max far-field (global) = %.3f  dB, Max far-field (plot) = %.3f  dB', tepe, tepe)
 'Normalization: None, Network offset = 0.000  dB'
 'Hpeak at: 0.100000  deg, Vpeak at: -1.000000  deg'
 'Plot label centering: On'
 ''
 ''
 ''
 'AKBABA'
 ''
 sprintf('NSI2000 V4.14.58, Filename:C:\\NSI2000\\Data\\AKBABA\\SN%s\\AKBABA_%s_%s.nsi', seriNo, stokNo, port)
 'Measurement date/time: 11/9/2026 23:16:11, Filetype: NSI-97/2000'
 ''
 ''
 'SENTETIK TEST VERISI (olcum degildir)'
 'Phase Center at X = 0 m,  Y = 0 m,   Z = -0.267 m'
 ''
 'Far-field display setup'
 '   Azimuth (deg)'
 sprintf('     Span = %.3f  deg, Center = 0.000  deg, #pts = %d    ', aci(end) - aci(1), n)
 sprintf('     Start= %.3f  deg, Stop = %.3f  deg, Delta = %.3f  deg', aci(1), aci(end), adim)
 '   Elevation (deg)'
 sprintf('     Span = %.3f  deg, Center = 0.000  deg, #pts = %d    ', aci(end) - aci(1), n)
 sprintf('     Start= %.3f  deg, Stop = %.3f  deg, Delta = %.3f  deg', aci(1), aci(end), adim)
 '   Plot rotation= 0.000  deg'
 '   Interpolation: Cubic'
 '   Coordinate system: Az/El; Polarization: L2 Az/El, Auto Tau: Off'
 'Far-field transform setup'
 '   FFT size:  512,  512'
 '   X/Y/Z shift= 0.000  m, 0.000  m, 0.000  m'
 '   Beam smear adjust: Off,   Filter Mode: Off, Zoom: Off'
 '   Probe setup: As-acquired '
 '   Probe model: OEWG WR22: 33.0-50.0 GHz'
 'Selected beam(s) 1 of 5'
 'Beam    Frequency        Y-axis  X-axis  Pol-axis'
 '----    ---------        ------  ------  --------'
 sprintf('%-8d%.7f  GHz  Y-axis  X-axis  Dual-pol', k, f)
 ''
 'Near-field setup:'
 'Data - Preprocessed'
 '   Truncation: Off'
 '   Amplitude tapering: Off'
 '   Network correction: Off'
 '   Probe/AUT Z-axis: On,K-correction: Off'
 '   MTIgain: Off, MTIphase: Off'
 ''
 'Near-field display setup:'
 '   X (m)'
 '     Span = 0.371563  m, Center = 0.000  m, #pts = 93    '
 '   Y (m)'
 '     Span = 0.371563  m, Center = 0.000  m, #pts = 93    '
 'Measured data:'
 '   X (Lambda)'
 '     Span = 0.371563  m, Center = 0.000  m, #pts = 93    '
 '     Start= -0.185781  m, Stop = 0.185781  m, Delta = 0.004039  m'
 '   Y (Lambda)'
 '     Span = 0.371563  m, Center = 0.000  m, #pts = 93    '
 '     Start= -0.185781  m, Stop = 0.185781  m, Delta = 0.004039  m'
 '   Aut Width/Height: 0.150  m, 0.150  m'
 '   H/V Max Far-field angles: 65.000  deg, 65.000  deg'
 '   Probe-to-AUT spacing: 0.050  m'
 '   Ref location X,Y,Z: 0.000  m, 0.000  m, -0.050  m'
 ''
 'Measurement type: NF Planar XY'
 'Scan options: CV Off, CP On, Bi-dir On, V-scan '
 'Beamset smear: 0.004039  m'
 'Scan plane compensation: Off'
 ''
 'Probe setup as acquired: '
 '   Probe model: OEWG WR22: 33.0-50.0 GHz'
 '   Probe-1: Lin-90(Ey), Probe-2:Lin-0(Ex)'
 ''
 'RF system:'
 'Integration time: 1.000 mSec'
 'Scan speed: 0.364013  m/sec'
 'Drift during scan (final - initial)'
 'Amp/Phase initial =  -6.06  dB,  -155.6  deg'
 'Amp/Phase drift   =  -0.013  dB,  -4.29  deg'
 ''
 ''};
fprintf(fid, '%s\r\n', s{:});
end

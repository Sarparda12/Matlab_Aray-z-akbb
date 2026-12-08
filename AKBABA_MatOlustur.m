function B = AKBABA_MatOlustur(D, okunacak, ilerlemeFcn, dosyaFcn)
%AKBABA_MATOLUSTUR NSI2000 metin dosyalarını .mat dosyalarına dönüştürür.
%
%   B = AKBABA_MatOlustur(D) AKBABA_DosyaBul çıktısındaki 25 metin dosyasını
%   AKBABA_NSIOku ile okur ve her birini D.Mat'taki .mat dosyasına yazar
%   (okuma_dual_pol_180derece.m'nin yaptığı gibi; ancak tek geçişte).
%
%   B = AKBABA_MatOlustur(D, OKUNACAK) yalnızca OKUNACAK(p,k) = true olan
%   dosyaları okur (p: D.Portlar sırası, k: D.FrekansMetin sırası). Diğerleri
%   için mevcut .mat dosyası kullanılır. Boş bırakılırsa tümü okunur.
%
%   B = AKBABA_MatOlustur(D, OKUNACAK, ILERLEMEFCN, DOSYAFCN)
%       ILERLEMEFCN(oran, mesaj) : genel ilerleme (oran: 0..1)
%       DOSYAFCN(p, k, durum, ipucu) : dosya durumu değiştiğinde çağrılır;
%           durum: 'okunuyor', 'okundu', 'mevcut', 'hata', 'durduruldu'
%   ILERLEMEFCN hata vererek (error) dönüştürmeyi durdurabilir; hata kimliği
%   'AKBABA:Durduruldu' ise dosya durumu 'durduruldu' olarak bildirilir.
%
%   DENETİMLER:
%       - Okuma denetimleri: bkz. AKBABA_NSIOku (eksik/kaymış satır = hata)
%       - Dosya başlığındaki frekans, dosya adındaki frekanstan farklıysa
%         HATA verilir (dosya yanlış adlandırılmış olabilir).
%       - Başlıktaki NSI ölçüm dosyası adında beklenen port (SUM, DIFF1...)
%         geçmiyorsa veya yolundaki SN klasörü seçilen klasörden farklıysa
%         UYARI üretilir (analiz durdurulmaz).
%
%   Çıktı B:
%       B.Bilgi{p,k}  : NSI_Bilgi (başlık bilgileri, bkz. AKBABA_NSIOku)
%       B.Okunan      : okunan dosya sayısı
%       B.Uyarilar    : uyarı metinleri
%       B.Sure_s      : toplam süre (saniye)
%
%   Bkz. AKBABA_DosyaBul, AKBABA_NSIOku, AKBABA_OruntuAnaliz

nP = numel(D.Portlar);
nF = numel(D.FrekansMetin);
if nargin < 2 || isempty(okunacak)
    okunacak = true(nP, nF);
end
if nargin < 3 || isempty(ilerlemeFcn)
    ilerlemeFcn = @(oran, mesaj) [];
end
if nargin < 4 || isempty(dosyaFcn)
    dosyaFcn = @(p, k, durum, ipucu) [];
end
if ~D.Tamam
    error('AKBABA:DosyaEksik', 'Metin dosyalarının tümü bulunamadı:\n%s', ...
        strjoin(D.Eksik, newline));
end

K = AKBABA_OruntuAnaliz();
K = K.Sabitler;
baslangic = tic;
B.Bilgi    = cell(nP, nF);
B.Okunan   = 0;
B.Uyarilar = {};

nOku = nnz(okunacak);
sira = 0;
snNSI = cell(nP, nF);            % başlıktaki NSI dosya yolundaki SN klasörü
for p = 1:nP
    P = D.Portlar{p};
    for k = 1:nF
        txt = D.Txt.(P){k};
        mat = D.Mat.(P){k};
        [~, ad, uz] = fileparts(txt);

        if ~okunacak(p, k)
            % Güncel .mat dosyası kullanılır (yalnızca bilgi alanı okunur)
            L = load(mat, 'NSI_Bilgi');
            B.Bilgi{p, k} = L.NSI_Bilgi;
            dosyaFcn(p, k, 'mevcut', sprintf('%s\nMevcut .mat dosyası kullanıldı:\n%s', ...
                [ad uz], mat));
            continue;
        end

        sira = sira + 1;
        mesaj = sprintf('Okunuyor (%d/%d): %s', sira, nOku, [ad uz]);
        ilerlemeFcn((sira - 1) / nOku, mesaj);
        dosyaFcn(p, k, 'okunuyor', mesaj);
        try
            S = AKBABA_NSIOku(txt, '', @(o) ilerlemeFcn((sira - 1 + 0.9 * o) / nOku, ''));
            I = S.NSI_Bilgi;

            % Başlıktaki frekans = dosya adındaki frekans olmalı
            if ~isfinite(I.Frekans_GHz)
                B.Uyarilar{end+1} = sprintf(['%s: dosya başlığında frekans bilgisi ' ...
                    'bulunamadı; dosya adındaki frekans (%s GHz) kabul edildi.'], ...
                    [ad uz], D.FrekansMetin{k});
            elseif abs(I.Frekans_GHz - K.Frekans_GHz(k)) > 1e-6
                error('AKBABA:FrekansUyusmuyor', ...
                    ['"%s" dosyasının başlığındaki frekans (%.4f GHz), dosya ' ...
                     'adındaki frekanstan (%s GHz) farklı. Dosya yanlış ' ...
                     'adlandırılmış olabilir.'], [ad uz], I.Frekans_GHz, D.FrekansMetin{k});
            end
            [u, snNSI{p, k}] = local_NSIYoluDenetle(I, P, [ad uz]);
            B.Uyarilar = [B.Uyarilar, u];

            ilerlemeFcn((sira - 1 + 0.9) / nOku, '');
            save(mat, '-struct', 'S', '-v7');
            clear S;
        catch ME
            if strcmp(ME.identifier, 'AKBABA:Durduruldu')
                dosyaFcn(p, k, 'durduruldu', sprintf('%s\nOkuma durduruldu; .mat dosyası yazılmadı.', [ad uz]));
            else
                dosyaFcn(p, k, 'hata', sprintf('%s\n%s', [ad uz], ME.message));
            end
            rethrow(ME);
        end
        B.Bilgi{p, k} = I;
        B.Okunan = B.Okunan + 1;
        dosyaFcn(p, k, 'okundu', sprintf(['%s\n%s  ->  %s\nÖlçüm tarihi: %s\n' ...
            'Hpeak = %.2f°, Vpeak = %.2f°, maks. = %.3f dB'], [ad uz], [ad uz], ...
            [local_Ad(mat)], I.OlcumTarihi, I.Hpeak_deg, I.Vpeak_deg, I.MaksFarField_dB));
    end
end
% Başlıklardaki NSI ölçüm dosyası yolları seçilen SN klasörüyle uyumlu mu?
sn = snNSI(~cellfun(@isempty, snNSI));
if ~isempty(D.KlasorSeriNo) && ~isempty(sn)
    farkli = sn(~strcmpi(sn, D.KlasorSeriNo));
    if ~isempty(farkli)
        B.Uyarilar{end+1} = sprintf(['%d dosyanın başlığındaki NSI ölçüm dosyası ' ...
            '%s klasöründe; seçilen klasör ise SN%s. Dosyalar başka bir üniteye ait ' ...
            'olabilir.'], numel(farkli), strjoin(strcat('SN', unique(farkli)), ', '), ...
            D.KlasorSeriNo);
    end
end
B.Sure_s = toc(baslangic);
ilerlemeFcn(1, sprintf('%d dosya okundu (%.0f s).', B.Okunan, B.Sure_s));
end

% =========================================================================
function [uyarilar, sn] = local_NSIYoluDenetle(I, port, dosyaAdi)
% Başlıktaki "Filename:" satırı (NSI ölçüm dosyası): port adı denetlenir; yol
% içindeki SN<No> klasörü döndürülür ('' = yok)
uyarilar = {};
sn = '';
nsi = I.NSIDosyasi;
if isempty(nsi)
    return;
end
parca = regexp(nsi, '[\\/]', 'split');
nsiAd = parca{end};
if isempty(regexp(nsiAd, ['(^|[_\-\s])' port '([_\-\s.]|$)'], 'once', 'ignorecase'))
    uyarilar{end+1} = sprintf(['%s: başlıktaki NSI ölçüm dosyası adı (%s) beklenen ' ...
        'port adını (%s) içermiyor. Dosyalar karışmış olabilir.'], dosyaAdi, nsiAd, port);
end
t = regexp(parca(1:end-1), '^SN[\s_\-]?([A-Za-z0-9]+)$', 'tokens', 'once', 'ignorecase');
t = t(~cellfun(@isempty, t));
if ~isempty(t)
    sn = t{end}{1};
end
end

% =========================================================================
function s = local_Ad(yol)
[~, a, u] = fileparts(yol);
s = [a u];
end

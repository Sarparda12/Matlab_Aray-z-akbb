function D = AKBABA_DosyaBul(klasor, stokNo)
%AKBABA_DOSYABUL SN klasöründeki 25 NSI2000 metin dosyasını bulur.
%
%   D = AKBABA_DosyaBul(KLASOR, STOKNO) KLASOR içinde her port (SUM, DIFF1,
%   DIFF2, SLB, SGH) ve her frekans (34.4, 34.7, 35, 35.3, 35.6 GHz) için
%   şu adlı dosyayı arar:
%
%       AKBABA_<STOKNO>_<PORT>_Frek<FREKANS>.txt
%       örnek: AKBABA_AB-7958-0082_SUM_Frek34.4.txt
%
%   Ad karşılaştırması büyük/küçük harfe duyarsızdır; frekans sayısal olarak
%   karşılaştırılır (35 ile 35.0 aynıdır). Aynı port/frekans için birden
%   fazla dosya varsa adında STOKNO geçen tercih edilir.
%
%   Her metin dosyası için oluşturulacak .mat dosyasının adı
%   okuma_dual_pol_180derece.m ile aynıdır: uzantısız addaki noktalar '_'
%   yapılır (AKBABA_AB-7958-0082_SUM_Frek34_4.mat) ve aynı klasöre yazılır.
%
%   Çıktı D:
%       D.Klasor        : klasör
%       D.KlasorSeriNo  : klasör adı SN<No> biçimindeyse seri numarası
%                         ('SN4' -> '4'), değilse ''
%       D.Portlar       : port adları (1 x 5)
%       D.FrekansMetin  : frekans yazımları (1 x 5)
%       D.Txt.(PORT){k} : metin dosyası tam yolu ('' = bulunamadı)
%       D.Mat.(PORT){k} : .mat dosyası tam yolu
%       D.Durum(p,k)    : .Tamam, .Metin (kısa), .Ipucu (ayrıntı)
%       D.MatDurum{p,k} : 'yok'    : .mat dosyası yok
%                         'guncel' : AKBABA_NSIOku ile bu metin dosyasından
%                                    oluşturulmuş; metin dosyası o zamandan
%                                    beri değişmemiş (yeniden okumak gerekmez)
%                         'yeniden': AKBABA_NSIOku ile oluşturulmuş ancak
%                                    metin dosyası değişmiş
%                         'eski'   : başka bir programla (ör. eski
%                                    okuma_dual_pol_180derece.m) oluşturulmuş
%       D.Tamam         : 25 dosyanın tümü bulunduysa true
%       D.Eksik         : bulunamayan / belirsiz dosyaların açıklamaları
%
%   Bkz. AKBABA_MatOlustur, AKBABA_Analiz_GUI

if nargin < 2
    stokNo = '';
end
K = AKBABA_OruntuAnaliz();
K = K.Sabitler;
nP = numel(K.Portlar);
nF = numel(K.FrekansMetin);

D.Klasor       = klasor;
D.KlasorSeriNo = local_KlasorSeriNo(klasor);
D.Portlar      = K.Portlar;
D.FrekansMetin = K.FrekansMetin;
D.Txt = struct();
D.Mat = struct();
D.Durum = repmat(struct('Tamam', false, 'Metin', '', 'Ipucu', ''), nP, nF);
D.MatDurum = repmat({'yok'}, nP, nF);
D.Eksik = {};

% Klasördeki .txt dosyaları ve adlarından çıkarılan port/frekans
liste = dir(klasor);
liste = liste(~[liste.isdir]);
adlar = {liste.name};
port = cell(size(adlar));
frek = nan(size(adlar));
for i = 1:numel(adlar)
    t = regexp(adlar{i}, '^(.*)_([A-Za-z0-9]+)_Frek(\d+(?:\.\d+)?)\.txt$', 'tokens', 'once', ...
        'ignorecase');
    if ~isempty(t)
        port{i} = upper(t{2});
        frek(i) = str2double(t{3});
    end
end

stokN = local_Normalize(stokNo);
for p = 1:nP
    P = K.Portlar{p};
    D.Txt.(P) = repmat({''}, 1, nF);
    D.Mat.(P) = repmat({''}, 1, nF);
    for k = 1:nF
        beklenen = sprintf('AKBABA_%s_%s_Frek%s.txt', stokNo, P, K.FrekansMetin{k});
        aday = find(strcmp(port, P) & abs(frek - K.Frekans_GHz(k)) < 1e-6);
        if numel(aday) > 1 && ~isempty(stokN)
            stokta = aday(cellfun(@(a) ~isempty(strfind(local_Normalize(a), stokN)), ...
                adlar(aday)));
            if ~isempty(stokta)
                aday = stokta;
            end
        end

        if numel(aday) == 1
            ad = adlar{aday};
            D.Txt.(P){k} = fullfile(klasor, ad);
            D.Durum(p, k).Tamam = true;
            D.Durum(p, k).Metin = 'Var';
            D.Durum(p, k).Ipucu = sprintf('%s  (%.1f MB)', ad, liste(aday).bytes / 2^20);
            if ~isempty(stokN) && isempty(strfind(local_Normalize(ad), stokN)) %#ok<STREMP>
                D.Durum(p, k).Ipucu = [D.Durum(p, k).Ipucu sprintf( ...
                    '\nUyarı: dosya adında stok numarası (%s) geçmiyor.', stokNo)];
            end
            [~, govde] = fileparts(ad);
            govde(govde == '.') = '_';
            D.Mat.(P){k} = fullfile(klasor, [govde '.mat']);
            D.MatDurum{p, k} = local_MatDurumu(D.Mat.(P){k}, liste(aday));
        elseif numel(aday) > 1
            D.Durum(p, k).Metin = 'Belirsiz';
            D.Durum(p, k).Ipucu = sprintf('Birden fazla dosya: %s', strjoin(adlar(aday), ', '));
            D.Eksik{end+1} = sprintf('%s %s GHz: birden fazla dosya (%s)', P, ...
                K.FrekansMetin{k}, strjoin(adlar(aday), ', '));
        else
            D.Durum(p, k).Metin = 'Yok';
            D.Durum(p, k).Ipucu = sprintf('Bulunamadı. Beklenen ad: %s', beklenen);
            D.Eksik{end+1} = sprintf('%s %s GHz: %s', P, K.FrekansMetin{k}, beklenen);
        end
    end
end
D.Tamam = all([D.Durum.Tamam]);
end

% =========================================================================
function durum = local_MatDurumu(matDosyasi, txtBilgi)
durum = 'yok';
if ~exist(matDosyasi, 'file')
    return;
end
durum = 'eski';
try
    degiskenler = whos('-file', matDosyasi);
    if ~any(strcmp({degiskenler.name}, 'NSI_Bilgi'))
        return;
    end
    L = load(matDosyasi, 'NSI_Bilgi');
    I = L.NSI_Bilgi;
    if ~isfield(I, 'Okuyan') || ~strcmp(I.Okuyan, 'AKBABA_NSIOku')
        return;
    end
    durum = 'yeniden';
    if isfield(I, 'KaynakBoyut') && isfield(I, 'KaynakTarihNum') && ...
            I.KaynakBoyut == txtBilgi.bytes && abs(I.KaynakTarihNum - txtBilgi.datenum) < 1e-5
        durum = 'guncel';
    end
catch
    % okunamayan .mat dosyası: yeniden oluşturulur
    durum = 'yeniden';
end
end

% =========================================================================
function s = local_KlasorSeriNo(klasor)
[~, ad] = fileparts(regexprep(klasor, '[\\/]+$', ''));
t = regexp(ad, '^SN[\s_\-]?([A-Za-z0-9]+)$', 'tokens', 'once', 'ignorecase');
if isempty(t)
    s = '';
else
    s = t{1};
end
end

% =========================================================================
function s = local_Normalize(s)
s = upper(regexprep(char(s), '[\s_\-\.]', ''));
end

function Sonuc = AKBABA_Dogrula_Okuma(txtKlasoru, eskiMatKlasoru, stokNo)
%AKBABA_DOGRULA_OKUMA Yeni okuyucuyu (AKBABA_NSIOku) eski .mat dosyalarıyla karşılaştırır.
%
%   AKBABA_Dogrula_Okuma(TXTKLASORU, ESKIMATKLASORU) TXTKLASORU'ndaki NSI2000
%   metin dosyalarını AKBABA_NSIOku ile okur (diske .mat yazmaz) ve
%   ESKIMATKLASORU'ndaki, eski okuma_dual_pol_180derece.m ile AYNI metin
%   dosyalarından oluşturulmuş .mat dosyalarıyla karşılaştırır.
%
%   Beklenen sonuç: yeni matrisler transpoze edildiğinde eski matrislerle
%   bit düzeyinde AYNI olmalıdır (veri kaybı yok; yalnızca satır/sütun düzeni
%   analiz kodunun beklediği hale getirilmiştir):
%       yeni.Roll0_Pattern_genlik.'  == eski.Roll0_Pattern_genlik   (ve faz,
%       Roll90 matrisleri), Az_ang ve El_ang aynı.
%
%   ÖNEMLİ: Arayüz .mat dosyalarını metin dosyalarının klasörüne yazar ve aynı
%   adlı eski dosyaların üzerine yazar (önce sorar). Eski .mat dosyalarını bu
%   karşılaştırma için AYRI bir klasöre kopyalayınız.
%
%   AKBABA_Dogrula_Okuma(..., STOKNO) dosya adlarındaki stok numarası
%   (varsayılan 'AB-7958-0082').
%
%   Örnek:
%       AKBABA_Dogrula_Okuma('C:\Olcum\SN4', 'C:\Olcum\SN4_eski_mat')
%
%   Bkz. AKBABA_NSIOku, okuma_dual_pol_180derece, AKBABA_Dogrula_Analiz

if nargin < 3 || isempty(stokNo)
    stokNo = 'AB-7958-0082';
end
D = AKBABA_DosyaBul(txtKlasoru, stokNo);
alanlar = {'Roll0_Pattern_genlik', 'Roll0_Pol_Pattern_faz', ...
           'Roll90_Pattern_genlik', 'Roll90_Pol_Pattern_faz'};

fprintf('\nYeni okuyucu - eski .mat karşılaştırması\n');
fprintf('Metin dosyaları : %s\nEski .mat       : %s\n\n', txtKlasoru, eskiMatKlasoru);
fprintf('%-44s %10s  %s\n', 'Dosya', 'Okuma (s)', 'Sonuç');
fprintf('%s\n', repmat('-', 1, 90));

Sonuc = struct('Dosya', {}, 'Sure_s', {}, 'Ayni', {}, 'Aciklama', {});
toplam = 0;
for p = 1:numel(D.Portlar)
    P = D.Portlar{p};
    for k = 1:numel(D.FrekansMetin)
        txt = D.Txt.(P){k};
        if isempty(txt)
            continue;
        end
        [~, ad] = fileparts(txt);
        matAd = ad;
        matAd(matAd == '.') = '_';
        eski = fullfile(eskiMatKlasoru, [matAd '.mat']);
        s = struct('Dosya', [ad '.txt'], 'Sure_s', NaN, 'Ayni', false, 'Aciklama', '');
        if ~exist(eski, 'file')
            s.Aciklama = 'eski .mat yok, atlandı';
        else
            t0 = tic;
            Y = AKBABA_NSIOku(txt, '');
            s.Sure_s = toc(t0);
            toplam = toplam + s.Sure_s;
            E = load(eski);
            if isfield(E, 'EksenDuzeni')
                s.Aciklama = 'karşılaştırılan .mat eski okuyucuya ait değil (yeni düzen)';
            else
                ayni = isequal(Y.Az_ang, E.Az_ang) && isequal(Y.El_ang, E.El_ang);
                fark = 0;
                for i = 1:numel(alanlar)
                    a = alanlar{i};
                    if isequal(size(Y.(a).'), size(E.(a)))
                        ayni = ayni && isequal(Y.(a).', E.(a));
                        fark = max(fark, max(abs(Y.(a)(:).' - reshape(E.(a).', 1, []))));
                    else
                        ayni = false;
                        fark = Inf;
                    end
                end
                s.Ayni = ayni;
                if ayni
                    s.Aciklama = 'AYNI (bit düzeyinde)';
                else
                    s.Aciklama = sprintf('FARKLI (en büyük fark %g)', fark);
                end
            end
        end
        fprintf('%-44s %10.1f  %s\n', s.Dosya, s.Sure_s, s.Aciklama);
        Sonuc(end+1) = s; %#ok<AGROW>
    end
end
fprintf('%s\n', repmat('-', 1, 90));
n = nnz([Sonuc.Ayni]);
fprintf('Karşılaştırılan: %d, aynı: %d. Toplam okuma süresi: %.1f s\n\n', ...
    nnz(isfinite([Sonuc.Sure_s])), n, toplam);
end

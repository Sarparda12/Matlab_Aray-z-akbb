function [R, O] = AKBABA_Dogrula_Analiz(matKlasoru, slbAdim, stokNo)
%AKBABA_DOGRULA_ANALIZ Yeni analizi (AKBABA_OruntuAnaliz) orijinal kodla karşılaştırır.
%
%   AKBABA_Dogrula_Analiz(MATKLASORU) MATKLASORU'ndaki 25 .mat dosyasını hem
%   AKBABA_OruntuAnaliz (arayüzün kullandığı) hem de AKBABA_OrijinalAnaliz
%   (AKBABA_Sonuc_Analiz_orjinal.m hesaplarının değiştirilmemiş kopyası) ile
%   analiz eder ve tüm değerleri karşılaştırır.
%
%   .mat dosyaları yeni okuyucuyla (arayüz) veya eski okuma_dual_pol_180derece.m
%   ile oluşturulmuş olabilir. Eski dosyalar her iki analizde de analiz
%   kodunun beklediği düzene transpoze edilir; ek olarak orijinal betiğin
%   eski dosyalarla verdiği (Az/El yer değiştirmiş) sonuçlar da gösterilir.
%
%   Orijinal SLB hesabı 18001 x 18001 ızgara kullanır: ~8-10 GB boş bellek
%   gerekir ve bu adım birkaç dakika sürebilir.
%
%   AKBABA_Dogrula_Analiz(MATKLASORU, SLBADIM) SLB ince ızgara adımını
%   değiştirir (varsayılan 0.01 = orijinal). Bellek yetmezse 0.02 deneyiniz;
%   karşılaştırma yine birebir olur (iki analiz de aynı adımı kullanır).
%
%   AKBABA_Dogrula_Analiz(MATKLASORU, SLBADIM, STOKNO) dosya adlarındaki stok
%   numarası (varsayılan 'AB-7958-0082').
%
%   Örnek:
%       AKBABA_Dogrula_Analiz('C:\Olcum\SN4')
%
%   Bkz. AKBABA_OruntuAnaliz, AKBABA_OrijinalAnaliz, AKBABA_Dogrula_Okuma

if nargin < 2 || isempty(slbAdim)
    slbAdim = 0.01;
end
if nargin < 3 || isempty(stokNo)
    stokNo = 'AB-7958-0082';
end
K = AKBABA_OruntuAnaliz();
K = K.Sabitler;

% .mat dosya yolları (okuma_dual_pol_180derece.m adlandırması)
M = struct();
eskiDuzen = false;
for p = 1:numel(K.Portlar)
    P = K.Portlar{p};
    for k = 1:numel(K.FrekansMetin)
        ad = sprintf('AKBABA_%s_%s_Frek%s', stokNo, P, K.FrekansMetin{k});
        ad(ad == '.') = '_';
        M.(P){k} = fullfile(matKlasoru, [ad '.mat']);
        if ~exist(M.(P){k}, 'file')
            error('AKBABA:Dogrulama', '.mat dosyası bulunamadı: %s', M.(P){k});
        end
    end
end
w = whos('-file', M.SUM{1});
eskiDuzen = ~any(strcmp({w.name}, 'EksenDuzeni'));
if eskiDuzen
    fprintf('\n.mat dosyaları eski okuma programının düzeninde (satır = Az).\n');
else
    fprintf('\n.mat dosyaları yeni okuyucunun düzeninde (satır = El).\n');
end

dg.SLBAdim = slbAdim;
fprintf('Yeni analiz (AKBABA_OruntuAnaliz) çalışıyor...\n');
t0 = tic;
R = AKBABA_OruntuAnaliz(M, [], dg);
tYeni = toc(t0);
fprintf('Orijinal kod (AKBABA_OrijinalAnaliz, SLB adımı %g) çalışıyor...\n', slbAdim);
t0 = tic;
O = AKBABA_OrijinalAnaliz(M, slbAdim, eskiDuzen);
tOrj = toc(t0);
fprintf('Süre: yeni %.1f s, orijinal %.1f s\n\n', tYeni, tOrj);

alanlar = {'Sum_Cross_pol_meas', 'Diff1_Cross_pol_meas', 'Diff2_Cross_pol_meas', ...
    'SGH_Cross_pol_meas', 'SLB_Cross_pol_meas', 'Sum_SLL_meas', 'SGH_SLL_meas', ...
    'Sum_HPBWaz_meas', 'Sum_HPBWel_meas', 'SLB_TdBBWaz_meas', 'SLB_TdBBWel_meas', ...
    'SumGain', 'Diff1Gain', 'Diff2Gain', 'SLBGain'};
fprintf('%-22s %-44s %-10s %s\n', 'Değer', 'Yeni analiz (5 frekans)', 'En büyük', 'Sonuç');
fprintf('%-22s %-44s %-10s\n', '', '', 'fark');
fprintf('%s\n', repmat('-', 1, 92));
hepsi = true;
for i = 1:numel(alanlar)
    a = alanlar{i};
    y = R.Olcum.(a);
    o = O.(a);
    ayni = isequaln(y, o);
    hepsi = hepsi && ayni;
    if ayni
        s = 'AYNI';
    else
        s = 'FARKLI';
    end
    fprintf('%-22s %-44s %-10.3g %s\n', a, sprintf('%9.3f', y), max(abs(y - o)), s);
end
kesit = {'SumAzKesit', 'SUM', 'Az'; 'SumElKesit', 'SUM', 'El'; ...
         'SLBAzKesit', 'SLB', 'Az'; 'SLBElKesit', 'SLB', 'El'};
G = R.Grafik;
for i = 1:size(kesit, 1)
    gi = find(strcmp({G.Tur}, 'oruntu') & strcmp({G.Port}, kesit{i, 2}) & ...
              strcmp({G.Kesit}, kesit{i, 3}), 1);
    ayni = true;
    for k = 1:numel(K.FrekansMetin)
        ayni = ayni && isequaln(O.(kesit{i, 1}){k}(:).', G(gi).Egri(k, :));
    end
    hepsi = hepsi && ayni;
    if ayni
        s = 'AYNI';
    else
        s = 'FARKLI';
    end
    fprintf('%-22s %-44s %-10s %s\n', ['Grafik: ' kesit{i, 1}], '(5 frekansın kesitleri)', '', s);
end
fprintf('%s\n', repmat('-', 1, 92));
if hepsi
    fprintf('SONUÇ: tüm değerler ve grafik kesitleri orijinal kodla birebir aynı.\n\n');
else
    fprintf('SONUÇ: farklı değerler var (yukarıdaki FARKLI satırları).\n\n');
end

if eskiDuzen
    % Orijinal betiğin eski .mat dosyalarıyla verdiği sonuçlar (transpozesiz):
    % Az/El düzeni karıştığı için Az ve El değerleri yer değiştirir.
    fprintf('Orijinal betik eski .mat dosyalarıyla (transpozesiz) çalıştırılıyor...\n');
    E = AKBABA_OrijinalAnaliz(M, slbAdim, false);
    fprintf('\nEksen düzeni etkisi (orijinal betik, eski .mat, transpozesiz):\n');
    ikili = {'Sum_HPBWaz_meas', 'Sum_HPBWel_meas'; 'SLB_TdBBWaz_meas', 'SLB_TdBBWel_meas'};
    for i = 1:size(ikili, 1)
        fprintf('  %-18s eski sonuç: %s\n', ikili{i, 1}, sprintf('%8.2f', E.(ikili{i, 1})));
        fprintf('  %-18s yeni sonuç: %s\n', ikili{i, 2}, sprintf('%8.2f', R.Olcum.(ikili{i, 2})));
        fprintf('  %-18s eski sonuç: %s\n', ikili{i, 2}, sprintf('%8.2f', E.(ikili{i, 2})));
        fprintf('  %-18s yeni sonuç: %s\n', ikili{i, 1}, sprintf('%8.2f', R.Olcum.(ikili{i, 1})));
    end
    fprintf(['  (Az ve El değerlerinin yer değiştirmesi beklenir; cross-pol, SLL ve ' ...
             'kazanç değişmez.)\n\n']);
end
end

function AKBABA_SonucRaporuYaz(dosyaYolu, bilgi, R)
%AKBABA_SONUCRAPORUYAZ Sonuç dosyasını (NSI_OruntuOlcum_Analiz_...txt) yazar.
%
%   AKBABA_SonucRaporuYaz(DOSYAYOLU, BILGI, R)
%
%   BILGI alanları (metin):
%       StokNo, SeriNo, IsimSoyisim, SicilNo, TestTarihi, YazilimVersiyonu
%   R : AKBABA_OruntuAnaliz çıktısı
%
%   Biçim CENK IFF arayüzünün sonuç dosyasıyla aynıdır:
%       Genel Bilgiler : 6 satır (stok no, seri no, personel, tarih, sürüm)
%       Test Sonuçları : her test için bir tablo (frekans, değer, limit, sonuç)
%   Limiti olmayan (bilgi amaçlı) testlerde limit ve sonuç sütunu '-' olur.
%   Ortalaması değerlendirilen testlerde (SUM SLL) frekans satırları bilgi
%   amaçlıdır; sonuç "Ortalama" satırında verilir.
%   Kodlama UTF-8, satır sonları CRLF'dir.
%
%   Bkz. AKBABA_OruntuAnaliz, AKBABA_Analiz_GUI

ayrac = repmat('#', 1, 94);

[fid, msj] = fopen(dosyaYolu, 'w', 'n', 'UTF-8');
if fid < 0
    error('AKBABA:RaporYazilamadi', 'Sonuç dosyası oluşturulamadı: %s\n(%s)', dosyaYolu, msj);
end
kapat = onCleanup(@() fclose(fid));

% ---------------- Genel Bilgiler ----------------------------------------
etiket = {'TEÜ Stok Numarası', 'TEÜ Seri Numarası', 'Personel İsim Soyisim', ...
          'Personel Sicil Numarası', 'Test Tarihi', 'Test Yazılım Versiyonu'};
deger  = {bilgi.StokNo, bilgi.SeriNo, bilgi.IsimSoyisim, ...
          bilgi.SicilNo, bilgi.TestTarihi, bilgi.YazilimVersiyonu};

fprintf(fid, '%s\r\n', ayrac);
fprintf(fid, '%s\r\n', 'Genel Bilgiler');
fprintf(fid, '%s\r\n', ayrac);
for i = 1:numel(etiket)
    fprintf(fid, '%-24s: %s\r\n', etiket{i}, deger{i});
end

% ---------------- Test Sonuçları -------------------------------------------
fprintf(fid, '%s\r\n', ayrac);
fprintf(fid, '%s\r\n', 'Test Sonuçları');
fprintf(fid, '%s\r\n', ayrac);
for i = 1:numel(R.Testler)
    T = R.Testler(i);
    ortalamali = strcmp(T.Kapsam, 'ortalama');
    fprintf(fid, '%12s %32s %14s %14s\r\n', 'Frekans(GHz)', T.Baslik, T.LimitBaslik, 'Sonuç');
    for k = 1:numel(T.Frekans_GHz)
        if T.Bilgi || ortalamali
            limit = '-';
            sonuc = '-';
        else
            limit = sprintf('%.4f', T.Limit);
            sonuc = local_Sonuc(T.Gecti, k);
        end
        fprintf(fid, '%12.2f %32.4f %14s %14s\r\n', T.Frekans_GHz(k), T.Deger(k), limit, sonuc);
    end
    if ortalamali
        if T.Bilgi
            limit = '-';
            sonuc = '-';
        else
            limit = sprintf('%.4f', T.Limit);
            sonuc = local_Sonuc(T.Gecti, 1);
        end
        fprintf(fid, '%12s %32.4f %14s %14s\r\n', 'Ortalama', T.Ortalama, limit, sonuc);
    end
    fprintf(fid, '%s\r\n', ayrac);
end
end

% =========================================================================
function s = local_Sonuc(gecti, k)
if numel(gecti) < k
    s = '-';                    % değerlendirme yok (analiz yapılmamış)
elseif gecti(k)
    s = 'GEÇTİ';
else
    s = 'KALDI';
end
end

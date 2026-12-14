function varargout = AKBABA_Analiz_GUI(varargin)
%AKBABA_ANALIZ_GUI AKBABA NSI örüntü ölçümü analiz arayüzü.
%
%   AKBABA_Analiz_GUI  arayüzü açar.
%
%   Kullanım:
%     1. TEÜ Seri Numarası, Personel İsim Soyisim ve Personel Sicil
%        Numarası alanlarını doldurun.
%     2. "Analiz" butonuna basın ve açılan pencerede NSI2000 metin
%        dosyalarının (5 port x 5 frekans = 25 adet .txt) bulunduğu SN
%        klasörünü (örn. ...\SN4) seçin.
%     3. Arayüz önce 25 metin dosyasını okuyup aynı klasöre 25 adet .mat
%        dosyası yazar (okuma_dual_pol_180derece.m'nin yaptığı gibi), sonra
%        bu .mat dosyalarını analiz eder (AKBABA_Sonuc_Analiz_orjinal.m ile
%        aynı hesaplar).
%     4. Sonuçlar tabloda ve grafiklerde gösterilir. Sonuç dosyası
%        (NSI_OruntuOlcum_Analiz_<StokNo>_SN<No>.txt) aynı klasöre kaydedilir.
%
%   Gerekli dosyalar (aynı klasörde):
%     AKBABA_Analiz_GUI.m, AKBABA_Analiz_GUI.fig, AKBABA_Analiz_GUI_FigOlustur.m,
%     AKBABA_DosyaBul.m, AKBABA_NSIOku.m, AKBABA_MatOlustur.m,
%     AKBABA_OruntuAnaliz.m, AKBABA_SonucRaporuYaz.m, FindBW.m, findpeaks2D.m
%
%   AKBABA_Analiz_GUI.fig yoksa ilk çalıştırmada AKBABA_Analiz_GUI_FigOlustur
%   tarafından otomatik oluşturulur. Daha sonra yerleşim GUIDE ile
%   düzenlenebilir:  guide AKBABA_Analiz_GUI
%
%   Analiz sabitleri (frekanslar, SGH kazanç tablosu, limitler) yalnızca
%   AKBABA_OruntuAnaliz.m içindeki local_Sabitler fonksiyonunda tanımlıdır.
%
%   Bkz. AKBABA_DosyaBul, AKBABA_MatOlustur, AKBABA_OruntuAnaliz,
%        AKBABA_SonucRaporuYaz, AKBABA_Analiz_GUI_FigOlustur

% Edit the above text to modify the response to help AKBABA_Analiz_GUI

% Last Modified by GUIDE v2.5 08-Dec-2026 12:00:00

% İlk çalıştırmada .fig dosyası yoksa yerleşimi oluştur
if nargin == 0
    AKBABA_Analiz_GUI_FigOlustur();
end

% Begin initialization code - DO NOT EDIT
gui_Singleton = 1;
gui_State = struct('gui_Name',       mfilename, ...
                   'gui_Singleton',  gui_Singleton, ...
                   'gui_OpeningFcn', @AKBABA_Analiz_GUI_OpeningFcn, ...
                   'gui_OutputFcn',  @AKBABA_Analiz_GUI_OutputFcn, ...
                   'gui_LayoutFcn',  [] , ...
                   'gui_Callback',   []);
if nargin && ischar(varargin{1})
    gui_State.gui_Callback = str2func(varargin{1});
end

if nargout
    [varargout{1:nargout}] = gui_mainfcn(gui_State, varargin{:});
else
    gui_mainfcn(gui_State, varargin{:});
end
% End initialization code - DO NOT EDIT


% --- Executes just before AKBABA_Analiz_GUI is made visible.
function AKBABA_Analiz_GUI_OpeningFcn(hObject, eventdata, handles, varargin)
% hObject    handle to figure
% handles    structure with handles and user data (see GUIDATA)
handles.output = hObject;

% Tekil (singleton) arayüz tekrar çağrıldığında yeniden başlatma
if isfield(handles, 'Baslatildi') && handles.Baslatildi
    guidata(hObject, handles);
    return;
end

handles.Ayar         = local_Ayarlar();
handles.Sonuc        = [];      % AKBABA_OruntuAnaliz çıktısı
handles.SonucBilgi   = [];      % analiz anındaki genel bilgiler
handles.RaporDosyasi = '';      % yazılan sonuç dosyasının tam yolu
handles.VeriKlasoru  = '';      % SN klasörü
handles.Dosyalar     = [];      % AKBABA_DosyaBul çıktısı

local_PencereYerlestir(hObject);

A = handles.Ayar;
set(handles.txtStokEtiketi, 'String', ['TEÜ Stok No: ' A.StokNo]);
set(handles.txtSurum, 'String', ['Arayüz sürümü ' A.ArayuzSurumu]);
set(handles.edtStokNo, 'String', A.StokNo);
set(handles.edtYazilimVersiyonu, 'String', local_YazilimVersiyonu(), ...
    'Tooltip', [local_YazilimVersiyonu() '  (MATLAB sürümünden otomatik alınır)']);
set(handles.edtTestTarihi, 'String', local_TarihMetni(datetime('now')));
local_KlasorKutusuSifirla(handles);
local_DosyaIzgarasiSifirla(handles);
local_SabitlerGoster(handles);
local_GrafikListesiAyarla(handles);
local_SonuclariSifirla(handles);
setappdata(hObject, 'AnalizSuruyor', false);
setappdata(hObject, 'DurdurIstegi', false);
setappdata(hObject, 'KapatIstegi', false);

% Test tarihi alanı için canlı saat
handles.tmrSaat = local_SaatBaslat(handles.edtTestTarihi);

handles.Baslatildi = true;
guidata(hObject, handles);

local_TabloSutunlariniAyarla(handles);
local_Durum(handles, 'Hazır. Bilgileri girip "Analiz" butonuna basınız.', 'bilgi');


% --- Outputs from this function are returned to the command line.
function varargout = AKBABA_Analiz_GUI_OutputFcn(hObject, eventdata, handles)
if isempty(handles)
    varargout{1} = [];
    return;
end
varargout{1} = handles.output;
if isfield(handles, 'edtSeriNo') && ishghandle(handles.edtSeriNo)
    uicontrol(handles.edtSeriNo);       % imleci ilk giriş alanına koy
end


% =========================================================================
%  GİRİŞ ALANLARI
% =========================================================================

function edtSeriNo_Callback(hObject, eventdata, handles)
local_GirisAlaniDegisti(hObject);


function edtIsimSoyisim_Callback(hObject, eventdata, handles)
local_GirisAlaniDegisti(hObject);


function edtSicilNo_Callback(hObject, eventdata, handles)
local_GirisAlaniDegisti(hObject);


% =========================================================================
%  ANALİZ
% =========================================================================

% --- Executes on button press in pbAnaliz.
function pbAnaliz_Callback(hObject, eventdata, handles)
A    = handles.Ayar;
hFig = handles.figure1;
if getappdata(hFig, 'AnalizSuruyor')
    return;
end

% 1) Zorunlu alanlar ------------------------------------------------------
[bilgi, eksik, ilkEksik] = local_GirdileriOku(handles);
if ~isempty(eksik)
    local_Durum(handles, 'Eksik bilgi: lütfen zorunlu alanları doldurunuz.', 'uyari');
    uiwait(warndlg(sprintf(['Analize başlamadan önce lütfen aşağıdaki ' ...
        'alanları doldurunuz:\n\n%s'], sprintf('   •  %s\n', eksik{:})), ...
        'Eksik Bilgi', 'modal'));
    if ishghandle(ilkEksik)
        uicontrol(ilkEksik);
    end
    return;
end

% 2) SN klasörü -----------------------------------------------------------
local_Durum(handles, 'NSI2000 metin dosyalarının bulunduğu SN klasörünü seçiniz...', 'bilgi');
klasor = uigetdir(local_BaslangicKlasoru(handles), ...
    'NSI2000 metin dosyalarının (25 adet .txt) bulunduğu SN klasörünü seçiniz');
if isequal(klasor, 0)
    local_Durum(handles, 'Analiz iptal edildi: veri klasörü seçilmedi.', 'uyari');
    return;
end
handles.VeriKlasoru = klasor;
local_SonKlasoruKaydet(klasor);
handles = local_DosyalariYenile(handles);
guidata(hObject, handles);
D = handles.Dosyalar;

if ~D.Tamam
    local_Durum(handles, 'Seçilen klasörde gerekli metin dosyaları eksik.', 'hata');
    uiwait(errordlg(local_EksikDosyaMesaji(D, A), 'Metin Dosyaları Eksik', 'modal'));
    return;
end

% 3) Klasör adı ile seri numarası tutarlı mı? -------------------------------
if ~isempty(D.KlasorSeriNo) && ~local_SeriAyni(bilgi.SeriNo, D.KlasorSeriNo)
    secim = questdlg(sprintf(['Seçilen klasörün adı (SN%s), girilen TEÜ seri ' ...
        'numarasıyla (%s) uyuşmuyor.\n\nYanlış klasör seçilmiş olabilir. ' ...
        'Yine de devam edilsin mi?'], D.KlasorSeriNo, bilgi.SeriNo), ...
        'Seri Numarası Uyuşmuyor', 'Devam Et', 'İptal', 'İptal');
    if ~strcmp(secim, 'Devam Et')
        local_Durum(handles, 'Analiz iptal edildi: seri numarası / klasör uyuşmazlığı.', 'uyari');
        return;
    end
end

% 4) Klasörde .mat dosyaları zaten varsa -----------------------------------
okunacak = true(size(D.MatDurum));
guncel = strcmp(D.MatDurum, 'guncel');
if any(guncel(:))
    secim = questdlg(sprintf(['Klasördeki %d .mat dosyası, aynı metin dosyalarından ' ...
        'bu arayüzle daha önce oluşturulmuş (metin dosyaları o zamandan beri ' ...
        'değişmemiş).\n\nBu .mat dosyaları kullanılsın mı? (Sonuçlar aynıdır; ' ...
        'metin dosyalarını yeniden okumak birkaç dakika sürer.)'], nnz(guncel)), ...
        'Mevcut .mat Dosyaları', 'Mevcut Dosyaları Kullan', 'Yeniden Oku', 'İptal', ...
        'Mevcut Dosyaları Kullan');
    switch secim
        case 'Mevcut Dosyaları Kullan'
            okunacak = ~guncel;
        case 'Yeniden Oku'
            % tümü okunur
        otherwise
            local_Durum(handles, 'Analiz iptal edildi.', 'uyari');
            return;
    end
end
eski = strcmp(D.MatDurum, 'eski') & okunacak;
if any(eski(:))
    secim = questdlg(sprintf(['Klasörde aynı adlı %d .mat dosyası var; bunlar başka ' ...
        'bir programla (ör. okuma_dual_pol_180derece.m) oluşturulmuş görünüyor.\n\n' ...
        'Yeni .mat dosyaları bunların ÜZERİNE YAZILACAK. Eski dosyaları saklamak ' ...
        'istiyorsanız İptal edip başka bir klasöre kopyalayınız.\n\n' ...
        'Devam edilsin mi?'], nnz(eski)), ...
        'Mevcut .mat Dosyaları', 'Üzerine Yaz', 'İptal', 'İptal');
    if ~strcmp(secim, 'Üzerine Yaz')
        local_Durum(handles, 'Analiz iptal edildi: mevcut .mat dosyalarına dokunulmadı.', 'uyari');
        return;
    end
end

% 5) Okuma ve analiz --------------------------------------------------------
local_ArayuzKilitle(hFig, true);
bitis = onCleanup(@() local_AnalizBitti(hFig)); %#ok<NASGU>

handles.Sonuc        = [];
handles.SonucBilgi   = [];
handles.RaporDosyasi = '';
guidata(hObject, handles);
local_SonuclariSifirla(handles);
set(handles.txtDurum, 'Tooltip', '');

testZamani = datetime('now');
nOku   = nnz(okunacak);
payOku = nOku / (nOku + 0.12 * numel(okunacak));   % okuma, toplam sürenin çoğu
try
    B = AKBABA_MatOlustur(D, okunacak, ...
        @(oran, mesaj) local_Ilerleme(handles, payOku * oran, mesaj), ...
        @(p, k, durum, ipucu) local_HucreDurumu(handles, p, k, durum, ipucu));
    R = AKBABA_OruntuAnaliz(D.Mat, ...
        @(oran, mesaj) local_Ilerleme(handles, payOku + (1 - payOku) * oran, mesaj));
catch ME
    if ~ishghandle(hFig)
        return;
    end
    local_Ilerleme(handles, [], '');
    if getappdata(hFig, 'KapatIstegi')
        return;                         % pencere kapatılacak (local_AnalizBitti)
    end
    local_ArayuzKilitle(hFig, false);
    if strcmp(ME.identifier, 'AKBABA:Durduruldu')
        local_Durum(handles, 'Analiz kullanıcı tarafından durduruldu.', 'uyari');
    else
        local_Durum(handles, 'Analiz tamamlanamadı. Ayrıntılar hata penceresinde.', 'hata');
        uiwait(errordlg(sprintf('Analiz sırasında hata oluştu:\n\n%s', ME.message), ...
            'Analiz Hatası', 'modal'));
    end
    return;
end

bilgi.StokNo           = A.StokNo;
bilgi.TestTarihi       = local_TarihMetni(testZamani);
bilgi.YazilimVersiyonu = local_YazilimVersiyonu();

sure = local_SureMetni(seconds(datetime('now') - testZamani));

handles.Sonuc      = R;
handles.SonucBilgi = bilgi;
guidata(hObject, handles);
local_SonuclariGoster(handles);
local_Ilerleme(handles, [], '');
local_ArayuzKilitle(hFig, false);       % sonuçlar hazır; sorulardan önce kilidi aç

% 6) Sonuç dosyası: SN klasörüne --------------------------------------------
dosyaAdi  = sprintf('%s%s_%s.txt', A.RaporOnEki, A.StokNo, local_DosyaAdiSeriNo(bilgi.SeriNo));
raporYolu = local_RaporYoluBelirle(fullfile(klasor, dosyaAdi));

if R.GenelSonuc
    sonucMetni = 'GENEL SONUÇ: GEÇTİ';
else
    sonucMetni = 'GENEL SONUÇ: KALDI';
end
if isempty(raporYolu)
    local_Durum(handles, sprintf(['Analiz tamamlandı (%s, %s). Sonuç dosyası ' ...
        'kaydedilmedi (kullanıcı iptal etti).'], sonucMetni, sure), 'uyari');
else
    try
        AKBABA_SonucRaporuYaz(raporYolu, bilgi, R);
        handles.RaporDosyasi = raporYolu;
        guidata(hObject, handles);
        local_SonucButonlariniAyarla(handles);
        [~, ad, uz] = fileparts(raporYolu);
        local_Durum(handles, sprintf('Analiz tamamlandı (%s, %s).  Sonuç dosyası kaydedildi: %s', ...
            sonucMetni, sure, [ad uz]), 'basari');
        set(handles.txtDurum, 'Tooltip', raporYolu);
    catch ME
        local_Durum(handles, 'Analiz tamamlandı ancak sonuç dosyası yazılamadı.', 'hata');
        uiwait(errordlg(sprintf('Sonuç dosyası yazılamadı:\n\n%s', ME.message), ...
            'Dosya Hatası', 'modal'));
    end
end

% 7) Uyarılar (analizi durdurmayan tutarsızlıklar) ----------------------------
uyarilar = [B.Uyarilar, R.Uyarilar];
if ~isempty(uyarilar)
    uiwait(warndlg(sprintf('Analiz tamamlandı; lütfen aşağıdaki uyarıları kontrol ediniz:\n\n%s', ...
        strjoin(strcat({'•  '}, uyarilar), sprintf('\n\n'))), 'Uyarılar', 'modal'));
end


% --- Executes on button press in pbDurdur.
function pbDurdur_Callback(hObject, eventdata, handles)
setappdata(handles.figure1, 'DurdurIstegi', true);
set(hObject, 'Enable', 'off', 'String', 'Durduruluyor');
local_Durum(handles, 'Durduruluyor... (okunmakta olan parça bittiğinde durur)', 'uyari');


% =========================================================================
%  DİĞER BUTONLAR
% =========================================================================

% --- Executes on button press in pbRaporAc.
function pbRaporAc_Callback(hObject, eventdata, handles)
f = handles.RaporDosyasi;
if isempty(f) || ~isfile(f)
    warndlg('Sonuç dosyası bulunamadı (taşınmış veya silinmiş olabilir).', ...
        'Sonuç Dosyası', 'modal');
    return;
end
try
    if ispc
        winopen(f);
    else
        open(f);
    end
catch
    edit(f);
end


% --- Executes on button press in pbTemizle.
function pbTemizle_Callback(hObject, eventdata, handles)
set([handles.edtSeriNo, handles.edtIsimSoyisim, handles.edtSicilNo], ...
    'String', '', 'BackgroundColor', [1 1 1]);
handles.Sonuc        = [];
handles.SonucBilgi   = [];
handles.RaporDosyasi = '';
handles.VeriKlasoru  = '';
handles.Dosyalar     = [];
guidata(hObject, handles);

local_KlasorKutusuSifirla(handles);
local_DosyaIzgarasiSifirla(handles);
local_SonuclariSifirla(handles);
set(handles.txtDurum, 'Tooltip', '');
local_Durum(handles, 'Form temizlendi. Yeni test için bilgileri giriniz.', 'bilgi');
uicontrol(handles.edtSeriNo);


% =========================================================================
%  GRAFİK
% =========================================================================

% --- Executes on selection change in popGrafik.
function popGrafik_Callback(hObject, eventdata, handles)
if ~isempty(handles.Sonuc)
    local_GrafikCiz(handles.axGrafik, handles.Sonuc, get(hObject, 'Value'), '');
end


% --- Executes on button press in pbAyriPencere.
function pbAyriPencere_Callback(hObject, eventdata, handles)
if isempty(handles.Sonuc)
    return;
end
secim      = get(handles.popGrafik, 'Value');
secenekler = get(handles.popGrafik, 'String');
b = handles.SonucBilgi;

hF = figure('Name', ['Örüntü Grafiği - ' secenekler{secim}], ...
    'NumberTitle', 'off', 'Color', [1 1 1], 'Units', 'pixels', ...
    'Position', [100 100 960 600]);
movegui(hF, 'center');
ax = axes('Parent', hF, 'NextPlot', 'add', 'FontSize', 10);
local_GrafikCiz(ax, handles.Sonuc, secim, ...
    sprintf('TEÜ Seri No: %s   |   Test Tarihi: %s', b.SeriNo, b.TestTarihi));


% =========================================================================
%  FİGÜR
% =========================================================================

% --- Executes when figure1 is resized.
function figure1_SizeChangedFcn(hObject, eventdata, handles)
if isstruct(handles) && isfield(handles, 'tblSonuclar')
    local_TabloSutunlariniAyarla(handles);
end


% --- Executes when user attempts to close figure1.
function figure1_CloseRequestFcn(hObject, eventdata, handles)
if isappdata(hObject, 'AnalizSuruyor') && getappdata(hObject, 'AnalizSuruyor')
    secim = questdlg(['Okuma / analiz sürüyor. Durdurup pencere kapatılsın mı? ' ...
        '(Tamamlanmış .mat dosyaları korunur.)'], 'Analiz Sürüyor', ...
        'Durdur ve Kapat', 'Vazgeç', 'Vazgeç');
    if strcmp(secim, 'Durdur ve Kapat') && ishghandle(hObject)
        setappdata(hObject, 'DurdurIstegi', true);
        setappdata(hObject, 'KapatIstegi', true);
    end
    return;
end
delete(hObject);


% --- Executes during object deletion, before destroying properties.
function figure1_DeleteFcn(hObject, eventdata, handles)
if isstruct(handles) && isfield(handles, 'tmrSaat')
    local_SaatDurdur(handles.tmrSaat);
end


% =========================================================================
%  YARDIMCI FONKSİYONLAR
% =========================================================================

function A = local_Ayarlar()
A.StokNo       = 'AB-7958-0082';
A.ArayuzSurumu = '1.0';
A.RaporOnEki   = 'NSI_OruntuOlcum_Analiz_';     % + <StokNo>_SN<No>.txt
A.Renk.Metin      = [0.145 0.165 0.196];
A.Renk.Soluk      = [0.408 0.443 0.502];
A.Renk.Gecti      = [0.118 0.533 0.271];
A.Renk.Kaldi      = [0.776 0.157 0.157];
A.Renk.Uyari      = [0.780 0.420 0.000];
A.Renk.Notr       = [0.553 0.588 0.643];
A.Renk.Vurgu      = [0.122 0.396 0.776];
A.Renk.HataliAlan = [1.000 0.918 0.918];
A.Renk.SaltOkunur = [0.957 0.965 0.976];
A.Renk.HucreVar   = [0.925 0.937 0.957];
A.Renk.HucreTamam = [0.871 0.941 0.890];
A.Renk.HucreUyari = [1.000 0.945 0.863];
% Grafik renkleri (5 frekans)
A.Renk.Egri = [0.000 0.447 0.741; 0.850 0.325 0.098; 0.466 0.674 0.188; ...
               0.494 0.184 0.556; 0.929 0.694 0.125];


function local_PencereYerlestir(hFig)
% Pencereyi ekrana sığacak şekilde boyutlandırır ve ortalar
boyut = [1320 820];
if isappdata(hFig, 'TasarimBoyutu')
    boyut = getappdata(hFig, 'TasarimBoyutu');
end
set(hFig, 'Units', 'pixels');
ekran = get(groot, 'ScreenSize');
olcek = min([1, 0.96*ekran(3)/boyut(1), 0.88*ekran(4)/boyut(2)]);
pos = get(hFig, 'Position');
pos(3:4) = round(boyut * olcek);
set(hFig, 'Position', pos);
movegui(hFig, 'center');


function s = local_YazilimVersiyonu()
s = ['MATLAB ' version];


function s = local_TarihMetni(t)
t.Format = 'dd.MM.yyyy HH:mm:ss';
s = char(t);


function s = local_SureMetni(sn)
if sn < 60
    s = sprintf('%.0f sn', sn);
else
    s = sprintf('%d dk %02.0f sn', floor(sn/60), mod(round(sn), 60));
end


function s = local_Temizle(s)
% Baştaki/sondaki boşlukları ve fazla iç boşlukları temizler
if iscell(s)
    s = strjoin(s, ' ');
end
s = strtrim(regexprep(char(s), '\s+', ' '));


function local_GirisAlaniDegisti(h)
metin = local_Temizle(get(h, 'String'));
set(h, 'String', metin);
if ~isempty(metin)
    set(h, 'BackgroundColor', [1 1 1]);
end


function [bilgi, eksik, ilkEksik] = local_GirdileriOku(handles)
% Zorunlu alanları okur; boş olanları vurgular
alanlar = { ...
    'edtSeriNo',      'SeriNo',      'TEÜ Seri Numarası'; ...
    'edtIsimSoyisim', 'IsimSoyisim', 'Personel İsim Soyisim'; ...
    'edtSicilNo',     'SicilNo',     'Personel Sicil Numarası'};
bilgi    = struct();
eksik    = {};
ilkEksik = [];
for i = 1:size(alanlar, 1)
    h = handles.(alanlar{i, 1});
    metin = local_Temizle(get(h, 'String'));
    set(h, 'String', metin);
    bilgi.(alanlar{i, 2}) = metin;
    if isempty(metin)
        eksik{end+1} = alanlar{i, 3}; %#ok<AGROW>
        set(h, 'BackgroundColor', handles.Ayar.Renk.HataliAlan);
        if isempty(ilkEksik)
            ilkEksik = h;
        end
    else
        set(h, 'BackgroundColor', [1 1 1]);
    end
end


function tf = local_SeriAyni(seri, klasorSeri)
% 'SN4', 'sn 4', '4', '04' -> aynı
a = local_SeriNormalize(seri);
b = local_SeriNormalize(klasorSeri);
na = str2double(a);
nb = str2double(b);
if ~isnan(na) && ~isnan(nb)
    tf = na == nb;
else
    tf = strcmp(a, b);
end


function s = local_SeriNormalize(s)
s = upper(regexprep(char(s), '[\s_\-]', ''));
s = regexprep(s, '^SN', '');


function s = local_DosyaAdiSeriNo(seri)
% Sonuç dosyası adındaki seri no: '4' -> 'SN4', 'sn 4' -> 'SN4'
s = regexprep(strtrim(char(seri)), '\s+', '');
if strncmpi(s, 'SN', 2)
    s = ['SN' s(3:end)];
else
    s = ['SN' s];
end
s = regexprep(s, '[\\/:*?"<>|]', '_');


function local_Durum(handles, metin, tur)
Rk = handles.Ayar.Renk;
switch tur
    case 'basari'
        renk = Rk.Gecti;
    case 'hata'
        renk = Rk.Kaldi;
    case 'uyari'
        renk = Rk.Uyari;
    otherwise
        renk = Rk.Metin;
end
set(handles.txtDurum, 'String', metin, 'ForegroundColor', renk);
drawnow;


function local_Ilerleme(handles, oran, mesaj)
% Durum çubuğundaki ilerleme göstergesi. oran = [] ise gizler.
% Analiz sırasında çağrıldığında Durdur isteğini de denetler.
hFig = handles.figure1;
if ~ishghandle(hFig)
    error('AKBABA:Durduruldu', 'Arayüz kapatıldı.');
end
if isempty(oran)
    set(handles.pnlIlerleme, 'Visible', 'off');
    drawnow;
    return;
end
oran = min(max(oran, 0), 1);
set(handles.pnlIlerlemeDolgu, 'Position', [0 0 max(oran, 0.005) 1]);
set(handles.pnlIlerleme, 'Visible', 'on');
if isempty(mesaj)
    drawnow;
else
    local_Durum(handles, mesaj, 'bilgi');
end
if ~ishghandle(hFig) || getappdata(hFig, 'DurdurIstegi')
    error('AKBABA:Durduruldu', 'Analiz kullanıcı tarafından durduruldu.');
end


function local_ArayuzKilitle(hFig, kilitli)
% Analiz sürerken kullanıcı etkileşimini kapatır / açar
if ~ishghandle(hFig)
    return;
end
handles = guidata(hFig);
temel = [handles.edtSeriNo, handles.edtIsimSoyisim, handles.edtSicilNo, ...
         handles.pbAnaliz, handles.pbTemizle];
if kilitli
    setappdata(hFig, 'AnalizSuruyor', true);
    setappdata(hFig, 'DurdurIstegi', false);
    setappdata(hFig, 'KapatIstegi', false);
    set([temel, handles.pbRaporAc, handles.popGrafik, handles.pbAyriPencere], ...
        'Enable', 'off');
    set(handles.pbDurdur, 'Visible', 'on', 'Enable', 'on', 'String', 'Durdur');
    set(hFig, 'Pointer', 'watch');
else
    setappdata(hFig, 'AnalizSuruyor', false);
    set(handles.pbDurdur, 'Visible', 'off');
    set(temel, 'Enable', 'on');
    local_SonucButonlariniAyarla(handles);
    set(hFig, 'Pointer', 'arrow');
end
drawnow;


function local_AnalizBitti(hFig)
% pbAnaliz_Callback bittiğinde (hata/durdurma dahil) çağrılır
if ~ishghandle(hFig)
    return;
end
local_ArayuzKilitle(hFig, false);
if getappdata(hFig, 'KapatIstegi')
    delete(hFig);
end


function local_SonucButonlariniAyarla(handles)
if isempty(handles.Sonuc)
    e = 'off';
else
    e = 'on';
end
set([handles.popGrafik, handles.pbAyriPencere], 'Enable', e);
if ~isempty(handles.RaporDosyasi) && isfile(handles.RaporDosyasi)
    e = 'on';
else
    e = 'off';
end
set(handles.pbRaporAc, 'Enable', e);


% ------------------------------------------------------------- Klasör/dosya

function k = local_BaslangicKlasoru(handles)
% Klasör seçim penceresinin açılacağı klasör: son kullanılan SN klasörünün
% bir üstü (yeni bir SN klasörü seçileceği için), yoksa arayüzün klasörü
adaylar = {};
if ~isempty(handles.VeriKlasoru)
    adaylar{end+1} = fileparts(handles.VeriKlasoru);
end
if ispref('AKBABA_Analiz_GUI', 'SonKlasor')
    adaylar{end+1} = fileparts(getpref('AKBABA_Analiz_GUI', 'SonKlasor'));
end
adaylar{end+1} = fileparts(mfilename('fullpath'));
k = pwd;
for i = 1:numel(adaylar)
    if ischar(adaylar{i}) && ~isempty(adaylar{i}) && isfolder(adaylar{i})
        k = adaylar{i};
        return;
    end
end


function local_SonKlasoruKaydet(k)
try
    setpref('AKBABA_Analiz_GUI', 'SonKlasor', k);
catch
    % Tercih kaydedilemezse sessizce devam et
end


function local_KlasorKutusuSifirla(handles)
set(handles.edtVeriKlasoru, ...
    'String', 'Analiz butonuna basıldığında sorulacaktır (SN klasörü)', ...
    'ForegroundColor', handles.Ayar.Renk.Soluk, ...
    'Tooltip', ['NSI2000 metin dosyalarının (25 adet) bulunduğu SN klasörü Analiz ' ...
                'butonuna basıldığında seçilir. .mat dosyaları ve sonuç dosyası ' ...
                'aynı klasöre kaydedilir.']);


function handles = local_DosyalariYenile(handles)
handles.Dosyalar = AKBABA_DosyaBul(handles.VeriKlasoru, handles.Ayar.StokNo);
set(handles.edtVeriKlasoru, ...
    'String', local_YolKisalt(handles.VeriKlasoru, 64), ...
    'ForegroundColor', handles.Ayar.Renk.Metin, ...
    'Tooltip', handles.VeriKlasoru);
D = handles.Dosyalar;
for p = 1:numel(D.Portlar)
    for k = 1:numel(D.FrekansMetin)
        d = D.Durum(p, k);
        if ~d.Tamam
            durum = lower(d.Metin);             % 'yok' / 'belirsiz'
        elseif strcmp(D.MatDurum{p, k}, 'guncel')
            durum = 'matvar';
        else
            durum = 'var';
        end
        local_HucreDurumu(handles, p, k, durum, d.Ipucu);
    end
end


function s = local_YolKisalt(yol, n)
if numel(yol) <= n
    s = yol;
else
    s = ['...' yol(end-n+4:end)];
end


function local_DosyaIzgarasiSifirla(handles)
K = AKBABA_OruntuAnaliz();
for p = 1:numel(K.Sabitler.Portlar)
    for k = 1:numel(K.Sabitler.FrekansMetin)
        local_HucreDurumu(handles, p, k, 'bos', '');
    end
end


function local_HucreDurumu(handles, p, k, durum, ipucu)
% 5 x 5 dosya ızgarasındaki bir hücrenin görünümü
h = handles.(sprintf('txtHucre%d%d', p, k));
if ~ishghandle(h)
    return;
end
Rk = handles.Ayar.Renk;
switch durum
    case 'bos'
        metin = '–';            arka = Rk.SaltOkunur; yazi = Rk.Soluk;
    case 'var'
        metin = 'txt';          arka = Rk.HucreVar;   yazi = Rk.Metin;
    case 'matvar'
        metin = 'txt + .mat';   arka = Rk.HucreVar;   yazi = Rk.Metin;
    case 'okunuyor'
        metin = 'Okunuyor';     arka = Rk.Vurgu;      yazi = [1 1 1];
    case 'okundu'
        metin = 'Okundu';       arka = Rk.HucreTamam; yazi = Rk.Gecti;
    case 'mevcut'
        metin = 'Mevcut .mat';  arka = Rk.HucreTamam; yazi = Rk.Gecti;
    case 'durduruldu'
        metin = 'Durduruldu';   arka = Rk.HucreUyari; yazi = Rk.Uyari;
    case 'belirsiz'
        metin = 'Belirsiz';     arka = Rk.HucreUyari; yazi = Rk.Uyari;
    case 'yok'
        metin = 'Yok';          arka = Rk.HataliAlan; yazi = Rk.Kaldi;
    otherwise                   % 'hata'
        metin = 'Hata';         arka = Rk.HataliAlan; yazi = Rk.Kaldi;
end
set(h, 'String', metin, 'BackgroundColor', arka, 'ForegroundColor', yazi, ...
    'Tooltip', ipucu);
drawnow limitrate;


function m = local_EksikDosyaMesaji(D, A)
satir = strcat({'   •  '}, D.Eksik);
if numel(satir) > 12
    satir = [satir(1:12), {sprintf('   ... ve %d dosya daha', numel(satir) - 12)}];
end
m = sprintf(['Seçilen klasörde gerekli 25 metin dosyasının tümü bulunamadı.\n\n' ...
    'Klasör:\n%s\n\nEksik / belirsiz dosyalar:\n%s\n\n' ...
    'Beklenen dosya adları (örnek): AKBABA_%s_SUM_Frek34.4.txt ... ' ...
    'AKBABA_%s_SGH_Frek35.6.txt\n(portlar: SUM, DIFF1, DIFF2, SLB, SGH; ' ...
    'frekanslar: 34.4, 34.7, 35, 35.3, 35.6)'], ...
    D.Klasor, strjoin(satir, newline), A.StokNo, A.StokNo);


function yol = local_RaporYoluBelirle(yol)
% Aynı adlı sonuç dosyası varsa kullanıcıya sorar. İptal: yol = ''
if ~isfile(yol)
    return;
end
[klasor, ad, uz] = fileparts(yol);
secim = questdlg(sprintf(['"%s" dosyası bu klasörde zaten mevcut.\n\n' ...
    'Mevcut dosyanın üzerine yazılsın mı, yoksa yeni bir dosya mı oluşturulsun?'], ...
    [ad uz]), 'Sonuç Dosyası Mevcut', ...
    'Üzerine Yaz', 'Yeni Dosya Oluştur', 'İptal', 'Yeni Dosya Oluştur');
switch secim
    case 'Üzerine Yaz'
        % yol aynen kullanılır
    case 'Yeni Dosya Oluştur'
        n = 2;
        while isfile(fullfile(klasor, sprintf('%s_%d%s', ad, n, uz)))
            n = n + 1;
        end
        yol = fullfile(klasor, sprintf('%s_%d%s', ad, n, uz));
    otherwise
        yol = '';
end


% --------------------------------------------------------- Sabitler bilgisi

function local_SabitlerGoster(handles)
% Analiz sabitlerini (yalnızca bilgi) Ölçüm Verileri kartının altına yazar
K = AKBABA_OruntuAnaliz();
K = K.Sabitler;
sgh = spline(K.SghKazancTablosu(:, 1), K.SghKazancTablosu(:, 2), K.Frekans_MHz);
sghMetin = strjoin(arrayfun(@(v) sprintf('%.2f', v), sgh, 'UniformOutput', false), ' · ');
satirlar = { ...
    'Sabitler (değiştirmek için: AKBABA_OruntuAnaliz.m içindeki local_Sabitler)'; ...
    sprintf('SGH kazancı (dBi, %s ... %s GHz): %s', K.FrekansMetin{1}, K.FrekansMetin{end}, sghMetin); ...
    sprintf('Cross-pol penceresi %g:%g:%g° · HPBW -%g dB · SLB genişliği -%g dB', ...
        K.CPPencere(1), K.CPPencere(2) - K.CPPencere(1), K.CPPencere(end), ...
        K.HPBWSeviye, K.SLBSeviye)};
ipucu = sprintf(['Analiz sabitleri (yalnızca bilgi):\n' ...
    'Frekanslar: %s GHz\nSGH kazancı (spline, dBi): %s\n' ...
    'Cross-pol ve maks. seviye penceresi: %g:%g:%g derece\n' ...
    'SUM -%g dB hüzme genişliği ızgarası: %g:%g:%g derece\n' ...
    'SLB -%g dB genişlik ızgarası: %g:%g:%g derece\n' ...
    'FindBW toleransı: %g dB\nLimitler: Test Sonuçları tablosundaki Limit sütunu'], ...
    strjoin(K.FrekansMetin, ', '), sghMetin, ...
    K.CPPencere(1), K.CPPencere(2) - K.CPPencere(1), K.CPPencere(end), ...
    K.HPBWSeviye, K.HPBWAralik(1), K.HPBWAdim, K.HPBWAralik(2), ...
    K.SLBSeviye, K.SLBAralik(1), K.SLBAdim, K.SLBAralik(2), K.BWTolerans);
set(handles.txtSabitler, 'String', satirlar, 'Tooltip', ipucu);


% --------------------------------------------------------- Sonuç gösterimi

function local_GrafikListesiAyarla(handles)
% Grafik listesi AKBABA_OruntuAnaliz'deki grafik tanımlarından alınır; .fig
% dosyası eski bir sürümle oluşturulmuş olsa da liste güncel olur.
R0 = AKBABA_OruntuAnaliz();
set(handles.popGrafik, 'String', {R0.Grafik.SecenekAdi}, 'Value', 1);


function local_SonuclariSifirla(handles)
local_TabloDoldur(handles, AKBABA_OruntuAnaliz());     % yalnızca test tanımları
local_GenelSonucGoster(handles, []);
local_GrafikBos(handles.axGrafik);
set([handles.popGrafik, handles.pbAyriPencere, handles.pbRaporAc], 'Enable', 'off');


function local_SonuclariGoster(handles)
R = handles.Sonuc;
local_TabloDoldur(handles, R);
local_GenelSonucGoster(handles, R.GenelSonuc);
local_GrafikCiz(handles.axGrafik, R, get(handles.popGrafik, 'Value'), '');


function local_TabloDoldur(handles, R)
% Satır = test; sütunlar: Parametre, Limit, 5 frekans, Ortalama, Sonuç
Rk = handles.Ayar.Renk;
nF = numel(R.Frekans_GHz);
veri = cell(numel(R.Testler), nF + 4);
for i = 1:numel(R.Testler)
    T = R.Testler(i);
    ortalamali = strcmp(T.Kapsam, 'ortalama');
    if T.Bilgi
        limit = '–';
    elseif ortalamali
        limit = sprintf('%s %g (ort.)', T.KosulMetni, T.Limit);
    else
        limit = sprintf('%s %g', T.KosulMetni, T.Limit);
    end
    satir = [{T.GuiAd, limit}, repmat({'–'}, 1, nF + 2)];
    if ~R.Bos
        for k = 1:nF
            s = sprintf('%.2f', T.Deger(k));
            if ~T.Bilgi && ~ortalamali && ~T.Gecti(k)
                s = local_Html(s, Rk.Kaldi, false);
            end
            satir{2 + k} = s;
        end
        s = sprintf('%.2f', T.Ortalama);
        if ortalamali && ~T.Bilgi && ~T.Gecti
            s = local_Html(s, Rk.Kaldi, false);
        end
        satir{nF + 3} = s;
        if T.Bilgi
            satir{nF + 4} = local_Html('Bilgi', Rk.Soluk, false);
        elseif all(T.Gecti)
            satir{nF + 4} = local_Html('GEÇTİ', Rk.Gecti, true);
        else
            satir{nF + 4} = local_Html('KALDI', Rk.Kaldi, true);
        end
    end
    veri(i, :) = satir;
end
set(handles.tblSonuclar, 'Data', veri);


function s = local_Html(metin, renk, kalin)
hex = sprintf('%02X', round(255 * renk));
if kalin
    s = sprintf('<html><b><font color="#%s">%s</font></b></html>', hex, metin);
else
    s = sprintf('<html><font color="#%s">%s</font></html>', hex, metin);
end


function local_GenelSonucGoster(handles, gecti)
Rk = handles.Ayar.Renk;
if isempty(gecti)
    renk  = Rk.Notr;
    metin = 'GENEL SONUÇ:  –';
elseif gecti
    renk  = Rk.Gecti;
    metin = 'GENEL SONUÇ:  GEÇTİ';
else
    renk  = Rk.Kaldi;
    metin = 'GENEL SONUÇ:  KALDI';
end
set(handles.pnlGenelSonuc, 'BackgroundColor', renk);
set(handles.txtGenelSonuc, 'BackgroundColor', renk, 'String', metin);


function local_TabloSutunlariniAyarla(handles)
% Sütun genişliklerini tablo genişliğine göre orantılı ayarlar
t = handles.tblSonuclar;
if ~ishghandle(t)
    return;
end
p = getpixelposition(t);
w = max(p(3) - 4, 400);
oran = [196 84 68 68 68 68 68 70 86];
oran = oran / sum(oran);
set(t, 'ColumnWidth', num2cell(floor(w * oran)));


function local_LejantKapat(ax)
try
    legend(ax, 'off');
catch
    % lejant yoksa yapılacak bir şey yok
end


function local_GrafikBos(ax)
local_LejantKapat(ax);
cla(ax);
title(ax, '');
set(ax, 'XLim', [-10 10], 'YLim', [-40 2], 'XTickMode', 'auto');
xlabel(ax, 'Açı - tepe noktasına göre (Derece)');
ylabel(ax, 'Normalize Genlik (dB)');
text(ax, 0.5, 0.5, 'Analiz tamamlandığında örüntü grafikleri burada görüntülenecektir.', ...
    'Units', 'normalized', 'HorizontalAlignment', 'center', ...
    'Color', [0.55 0.58 0.63], 'FontSize', 10, 'HitTest', 'off');


function local_GrafikCiz(ax, R, secim, altBaslik)
% secim: R.Grafik sırası (= popGrafik listesi; bkz. AKBABA_OruntuAnaliz
% local_BosGrafik). Her grafikte 5 frekansın normalize kesitleri:
%   'oruntu': Roll0 kesitleri (SUM/SLB orijinal analizdeki gibi; DIFF1/DIFF2
%             SUM tepe noktasından geçer). Açı ekseni tepe noktasına göre.
%   'capraz': Roll0 (düz) ve Roll90 (kesikli) kesitleri, ızgara merkezinden
%             geçer; gölgeli alan cross-pol penceresi.
local_LejantKapat(ax);
cla(ax);
set(ax, 'NextPlot', 'add');
G = R.Grafik(secim);
renk = [0.000 0.447 0.741; 0.850 0.325 0.098; 0.466 0.674 0.188; ...
        0.494 0.184 0.556; 0.929 0.694 0.125];
nF = size(G.Egri, 1);
capraz = strcmp(G.Tur, 'capraz');

% Dikey eksen: tüm eğrileri kapsar, en fazla 60 dB derinlik
tum = G.Egri(:);
if capraz
    tum = [tum; G.Egri2(:)];
end
tum = tum(isfinite(tum));
if isempty(tum)
    tum = [-40; 0];
end
enAlt = min(tum);
if isfinite(G.Seviye)
    enAlt = min(enAlt, G.Seviye - 5);
end
yAlt = max(-60, 10 * floor(enAlt / 10));
yUst = max(2, ceil(max(tum)) + 2);

% Cross-pol penceresi (eğrilerin arkasında)
if ~isempty(G.Pencere)
    patch(ax, G.Pencere([1 2 2 1]), [yAlt yAlt yUst yUst], [0.122 0.396 0.776], ...
        'FaceAlpha', 0.10, 'EdgeColor', 'none', 'HandleVisibility', 'off', 'HitTest', 'off');
end
h = cell(1, nF);
for k = 1:nF
    c = renk(1 + mod(k-1, size(renk, 1)), :);
    h{k} = plot(ax, G.Aci, G.Egri(k, :), '-', 'Color', c, 'LineWidth', 1.4);
    if capraz
        plot(ax, G.Aci, G.Egri2(k, :), '--', 'Color', c, 'LineWidth', 1.1, ...
            'HandleVisibility', 'off');
    end
end
if isfinite(G.Seviye)
    plot(ax, G.XLim, [G.Seviye G.Seviye], '--', 'Color', [0.45 0.47 0.50], ...
        'LineWidth', 1, 'HandleVisibility', 'off');
end
set(ax, 'XLim', G.XLim, 'YLim', [yAlt yUst], 'XTick', G.XTick, ...
    'XGrid', 'on', 'YGrid', 'on', 'Box', 'on');
xlabel(ax, G.XEtiket);
ylabel(ax, 'Normalize Genlik (dB)');
legend(ax, [h{:}], strcat(R.Sabitler.FrekansMetin(1:nF), ' GHz'), 'Location', 'northeast');

% Bilgi kutusu: genişlik / cross-pol değerleri ve açıklama
kutu = {};
if ~isempty(G.Not)
    kutu{end+1} = G.Not;
end
if ~isempty(G.DegerAdi)
    kutu{end+1} = sprintf('%s: %s', G.DegerAdi, strjoin(arrayfun(@(v) sprintf('%.2f', v), ...
        G.Deger, 'UniformOutput', false), ' / '));
end
if ~isempty(kutu)
    text(ax, 0.012, 0.965, kutu, ...
        'Units', 'normalized', 'VerticalAlignment', 'top', ...
        'FontSize', get(ax, 'FontSize'), 'BackgroundColor', [1 1 1], ...
        'EdgeColor', [0.80 0.82 0.85], 'Margin', 3, 'HitTest', 'off');
end
if isempty(altBaslik)
    title(ax, '');
else
    title(ax, G.Baslik);
    subtitle(ax, altBaslik);
end


% ------------------------------------------------------------- Canlı saat

function t = local_SaatBaslat(hEdit)
try
    eski = timerfindall('Tag', 'AKBABA_Analiz_GUI_Saat');
    if ~isempty(eski)
        stop(eski);
        delete(eski(isvalid(eski)));
    end
catch
end
t = timer( ...
    'Tag',           'AKBABA_Analiz_GUI_Saat', ...
    'Name',          'AKBABA_Analiz_GUI_Saat', ...
    'ExecutionMode', 'fixedSpacing', ...
    'Period',        1, ...
    'BusyMode',      'drop', ...
    'TimerFcn',      @(tm, ~) local_SaatGuncelle(tm, hEdit), ...
    'StopFcn',       @(tm, ~) local_SaatSil(tm));
start(t);


function local_SaatGuncelle(tm, hEdit)
if ishghandle(hEdit)
    set(hEdit, 'String', local_TarihMetni(datetime('now')));
else
    stop(tm);
end


function local_SaatSil(tm)
if isvalid(tm)
    delete(tm);
end


function local_SaatDurdur(t)
try
    if isa(t, 'timer') && isvalid(t)
        if strcmp(get(t, 'Running'), 'on')
            stop(t);            % StopFcn zamanlayıcıyı siler
        else
            delete(t);
        end
    end
catch
end

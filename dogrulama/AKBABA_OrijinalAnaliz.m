function O = AKBABA_OrijinalAnaliz(matDosyalari, slbAdim, devrik)
%AKBABA_ORIJINALANALIZ AKBABA_Sonuc_Analiz_orjinal.m hesaplarının kopyası.
%
%   YALNIZCA DOĞRULAMA İÇİNDİR. Arayüz bu fonksiyonu kullanmaz.
%
%   O = AKBABA_OrijinalAnaliz(MAT) orijinal betikteki hesapları (cross-pol,
%   SLL, SUM HPBW, SLB -10 dB genişliği, kazanç) satır satır aynı biçimde
%   yapar; yalnızca dosya yolları MAT yapısından alınır (MAT.SUM{k} ...,
%   bkz. AKBABA_OruntuAnaliz) ve grafik çizilmez. SLB hesabında orijinaldeki
%   18001 x 18001 ızgara kullanılır: ~8-10 GB bellek gerekir.
%
%   O = AKBABA_OrijinalAnaliz(MAT, SLBADIM) SLB ince ızgarasının adımını
%   değiştirir (orijinal: 0.01). Belleği az bilgisayarlarda karşılaştırma
%   için kullanılır; bu durumda AKBABA_OruntuAnaliz de aynı adımla
%   çalıştırılmalıdır (bkz. AKBABA_Dogrula_Analiz).
%
%   O = AKBABA_OrijinalAnaliz(MAT, SLBADIM, DEVRIK) DEVRIK = true ise
%   yüklenen genlik matrislerini transpoze eder (eski okuma_dual_pol_180derece
%   çıktısını analiz kodunun beklediği satır = El düzenine çevirmek için).
%
%   Çıktı O: orijinal koddaki değişkenler (1 x 5 satır vektörleri) ve
%   grafik kesitleri (O.SumAzKesit{k}, O.SumElKesit{k}, O.SLBAzKesit{k},
%   O.SLBElKesit{k}).

if nargin < 2 || isempty(slbAdim)
    slbAdim = 0.01;
end
if nargin < 3 || isempty(devrik)
    devrik = false;
end

% ---- AKBABA_Sonuc_Analiz_orjinal.m (satır 9-57) ----------------------------
Sum_Cross_pol_meas=zeros(5,1);
SGH_Cross_pol_meas=zeros(5,1);
Diff1_Cross_pol_meas=zeros(5,1);
Diff2_Cross_pol_meas=zeros(5,1);
SLB_Cross_pol_meas=zeros(5,1);
Sum_SLL_meas=zeros(5,1);
SGH_SLL_meas=zeros(5,1);
Sum_HPBWaz_meas=zeros(5,1);
Sum_HPBWel_meas=zeros(5,1);
SLB_TdBBWaz_meas=zeros(5,1);
SLB_TdBBWel_meas=zeros(5,1);

[Az_ang1,El_ang1]=meshgrid(87:0.5:93,87:0.5:93);
[Az_ang_interp,El_ang_interp]=meshgrid(80:0.01:100,80:0.01:100);
[Az_ang_interp2,El_ang_interp2]=meshgrid(0:slbAdim:180,0:slbAdim:180);
Az_ang2=80:0.01:100;
El_ang2=80:0.01:100;
Az_ang3=0:slbAdim:180;
El_ang3=0:slbAdim:180;

SGHGain=[18000	12.1;
19000	12.8;
20000	13;
21000	12.9;
22000	12.9;
23000	13.8;
24000	14.1;
25000	14;
26000	14.2;
27000	14.6;
28000	14.7;
29000	14.4;
30000	14.2;
31000	14.1;
32000	14.6;
33000	14.6;
34000	14.5;
35000	14.2;
36000	14.3;
37000	14.5;
38000	14.3;
39000	14;
40000	14.8;
];
xq=34400:300:35600;
SGHSpline=spline(squeeze(SGHGain(:,1)),squeeze(SGHGain(:,2)),xq);
index=1;

O.SumAzKesit = cell(1, 5);
O.SumElKesit = cell(1, 5);
O.SLBAzKesit = cell(1, 5);
O.SLBElKesit = cell(1, 5);

for ii=1:5

%% SUM PORTU
    SUM=local_Yukle(matDosyalari.SUM{ii}, devrik);

    Pattern_genlikRoll0=interp2(SUM.Az_ang,SUM.El_ang,SUM.Roll0_Pattern_genlik,Az_ang1,El_ang1);
    Pattern_genlikRoll90=interp2(SUM.Az_ang,SUM.El_ang,SUM.Roll90_Pattern_genlik,Az_ang1,El_ang1);
    Sum_Cross_pol_meas(index)=mean(Pattern_genlikRoll0(:)-Pattern_genlikRoll90(:));
    [~,~,~,SLL,~,~ ] = findpeaks2D( SUM.Roll0_Pattern_genlik,SUM.Az_ang,SUM.El_ang );
    Sum_SLL_meas(index)=SLL;

	maxsumlevel(index)=max(max(Pattern_genlikRoll0)); %#ok<AGROW>

    PatternHPBW=interp2(SUM.Az_ang,SUM.El_ang,SUM.Roll0_Pattern_genlik,Az_ang_interp,El_ang_interp);
    [C1,I1]=max(PatternHPBW);
    [~,I2]=max(C1);
    Az_ang0=Az_ang_interp(I1(I2),I2);El_ang0=El_ang_interp(I1(I2),I2);
    Az_ang_interp_new=Az_ang2+(90-Az_ang0);
    El_ang_interp_new=El_ang2+(90-El_ang0);
    PatternHPBWAz=interp2(Az_ang_interp_new,El_ang_interp_new,PatternHPBW,Az_ang2,90);
    PatternHPBWEl=interp2(Az_ang_interp_new,El_ang_interp_new,PatternHPBW,90,El_ang2);
    [ HPBWaz] = FindBW(PatternHPBWAz, 3, 0.01, 0.01);
    [ HPBWel] = FindBW(PatternHPBWEl, 3, 0.01, 0.01);
    Sum_HPBWaz_meas(index)=HPBWaz;
    Sum_HPBWel_meas(index)=HPBWel;
    O.SumAzKesit{index} = PatternHPBWAz-max(PatternHPBWAz);
    O.SumElKesit{index} = PatternHPBWEl-max(PatternHPBWEl);
    clear SUM PatternHPBW

%% SGH Anteni
    CROSSUM=local_Yukle(matDosyalari.SGH{ii}, devrik);
    Pattern_genlikRoll0=interp2(CROSSUM.Az_ang,CROSSUM.El_ang,CROSSUM.Roll0_Pattern_genlik,Az_ang1,El_ang1);
    Pattern_genlikRoll90=interp2(CROSSUM.Az_ang,CROSSUM.El_ang,CROSSUM.Roll90_Pattern_genlik,Az_ang1,El_ang1);
    SGH_Cross_pol_meas(index)=mean(Pattern_genlikRoll0(:)-Pattern_genlikRoll90(:));
    [~,~,~,SLL,~,~ ] = findpeaks2D( CROSSUM.Roll0_Pattern_genlik,CROSSUM.Az_ang,CROSSUM.El_ang );
    SGH_SLL_meas(index)=SLL;

	maxsghlevel(index)=max(max(Pattern_genlikRoll0)); %#ok<AGROW>
    clear CROSSUM

%% DIFF-1 PORTU
    DIFF1=local_Yukle(matDosyalari.DIFF1{ii}, devrik);
    Pattern_genlikRoll0=interp2(DIFF1.Az_ang,DIFF1.El_ang,DIFF1.Roll0_Pattern_genlik,Az_ang1,El_ang1);
    Pattern_genlikRoll90=interp2(DIFF1.Az_ang,DIFF1.El_ang,DIFF1.Roll90_Pattern_genlik,Az_ang1,El_ang1);
    Diff1_Cross_pol_meas(index)=mean(Pattern_genlikRoll0(:)-Pattern_genlikRoll90(:));

    maxdiff1level(index)=max(max(Pattern_genlikRoll0)); %#ok<AGROW>
    clear DIFF1

%% DIFF-2 PORTU
    DIFF2=local_Yukle(matDosyalari.DIFF2{ii}, devrik);
    Pattern_genlikRoll0=interp2(DIFF2.Az_ang,DIFF2.El_ang,DIFF2.Roll0_Pattern_genlik,Az_ang1,El_ang1);
    Pattern_genlikRoll90=interp2(DIFF2.Az_ang,DIFF2.El_ang,DIFF2.Roll90_Pattern_genlik,Az_ang1,El_ang1);
    Diff2_Cross_pol_meas(index)=mean(Pattern_genlikRoll0(:)-Pattern_genlikRoll90(:));

    maxdiff2level(index)=max(max(Pattern_genlikRoll0)); %#ok<AGROW>
    clear DIFF2

%% SLB PORTU
    SLB=local_Yukle(matDosyalari.SLB{ii}, devrik);
    Pattern_genlikRoll0=interp2(SLB.Az_ang,SLB.El_ang,SLB.Roll0_Pattern_genlik,Az_ang1,El_ang1);
    Pattern_genlikRoll90=interp2(SLB.Az_ang,SLB.El_ang,SLB.Roll90_Pattern_genlik,Az_ang1,El_ang1);
    SLB_Cross_pol_meas(index)=mean(Pattern_genlikRoll0(:)-Pattern_genlikRoll90(:));

    maxslblevel(index)=max(max(Pattern_genlikRoll0)); %#ok<AGROW>

    PatternTdBBW=interp2(SLB.Az_ang,SLB.El_ang,SLB.Roll0_Pattern_genlik,Az_ang_interp2,El_ang_interp2);[C1,I1]=max(PatternTdBBW);[~,I2]=max(C1);
    Az_ang0=Az_ang_interp2(I1(I2),I2);El_ang0=El_ang_interp2(I1(I2),I2);
    Az_ang_interp_new=Az_ang3+(90-Az_ang0);
    El_ang_interp_new=El_ang3+(90-El_ang0);
    PatternTdBBWAz=interp2(Az_ang_interp_new,El_ang_interp_new,PatternTdBBW,Az_ang3,90);
    PatternTdBBWEl=interp2(Az_ang_interp_new,El_ang_interp_new,PatternTdBBW,90,El_ang3);
    [ TdBBWaz] = FindBW(PatternTdBBWAz, 10, 0.01, slbAdim);
    [ TdBBWel] = FindBW(PatternTdBBWEl, 10, 0.01, slbAdim);
    SLB_TdBBWaz_meas(index)=TdBBWaz;
    SLB_TdBBWel_meas(index)=TdBBWel;
    O.SLBAzKesit{index} = PatternTdBBWAz-max(PatternTdBBWAz);
    O.SLBElKesit{index} = PatternTdBBWEl-max(PatternTdBBWEl);
    clear SLB PatternTdBBW

    index=index+1;

end

SumGain=maxsumlevel-maxsghlevel+SGHSpline;
Diff1Gain=maxdiff1level-maxsghlevel+SGHSpline;
Diff2Gain=maxdiff2level-maxsghlevel+SGHSpline;
SLBGain=maxslblevel-maxsghlevel+SGHSpline;

% ---- Çıktı (satır vektörü olarak) -------------------------------------------
ad = {'Sum_Cross_pol_meas', 'Diff1_Cross_pol_meas', 'Diff2_Cross_pol_meas', ...
      'SGH_Cross_pol_meas', 'SLB_Cross_pol_meas', 'Sum_SLL_meas', 'SGH_SLL_meas', ...
      'Sum_HPBWaz_meas', 'Sum_HPBWel_meas', 'SLB_TdBBWaz_meas', 'SLB_TdBBWel_meas', ...
      'maxsumlevel', 'maxsghlevel', 'maxdiff1level', 'maxdiff2level', 'maxslblevel', ...
      'SGHSpline', 'SumGain', 'Diff1Gain', 'Diff2Gain', 'SLBGain'};
deger = {Sum_Cross_pol_meas, Diff1_Cross_pol_meas, Diff2_Cross_pol_meas, ...
      SGH_Cross_pol_meas, SLB_Cross_pol_meas, Sum_SLL_meas, SGH_SLL_meas, ...
      Sum_HPBWaz_meas, Sum_HPBWel_meas, SLB_TdBBWaz_meas, SLB_TdBBWel_meas, ...
      maxsumlevel, maxsghlevel, maxdiff1level, maxdiff2level, maxslblevel, ...
      SGHSpline, SumGain, Diff1Gain, Diff2Gain, SLBGain};
for i = 1:numel(ad)
    O.(ad{i}) = deger{i}(:).';
end
end

% =========================================================================
function S = local_Yukle(dosya, devrik)
S = load(dosya);
if devrik
    S.Roll0_Pattern_genlik  = S.Roll0_Pattern_genlik.';
    S.Roll90_Pattern_genlik = S.Roll90_Pattern_genlik.';
end
end

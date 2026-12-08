%Guncelleme Tarihi: 31.10.2023 / Sat?r 69

clear all
close all
clc
dbstop if error

colorm=[0 0 1;0 1 0;0 1 1;1 0 0;1 0 1;1 1 0;1 1 1];
Sum_Cross_pol_meas=zeros(5,1);
SGH_Cross_pol_meas=zeros(5,1);
Diff1_Cross_pol_meas=zeros(5,1);
Diff2_Cross_pol_meas=zeros(5,1);
SLB_Cross_pol_meas=zeros(5,1);
Sum_SLL_meas=zeros(5,1);
SGH_SLL_meas=zeros(5,1);
Sum_HPBWaz_meas=zeros(5,1);
Sum_HPBWel_meas=zeros(5,1);
SGH_HPBWaz_meas=zeros(5,1);
SGH_HPBWel_meas=zeros(5,1);
SLB_TdBBWaz_meas=zeros(5,1);
SLB_TdBBWel_meas=zeros(5,1);

[Az_ang1,El_ang1]=meshgrid(87:0.5:93,87:0.5:93);
[Az_ang_interp,El_ang_interp]=meshgrid(80:0.01:100,80:0.01:100);
[Az_ang_interp2,El_ang_interp2]=meshgrid(0:0.01:180,0:0.01:180);
Az_ang2=80:0.01:100;
El_ang2=80:0.01:100;
Az_ang3=0:0.01:180;
El_ang3=0:0.01:180;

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

figure

for ii={'34.4' '34.7' '35' '35.3' '35.6'}

%% SUM PORTU
    Dosya_adi=['C:\Users\ardaaribas\Desktop\SN4\AKBABA_AB-7958-0082_SUM_Frek' char(ii)];
    Dosya_adi(strfind(Dosya_adi,'.'))='_';
    SUM=load(Dosya_adi);

    Pattern_genlikRoll0=interp2(SUM.Az_ang,SUM.El_ang,SUM.Roll0_Pattern_genlik,Az_ang1,El_ang1);
    Pattern_genlikRoll90=interp2(SUM.Az_ang,SUM.El_ang,SUM.Roll90_Pattern_genlik,Az_ang1,El_ang1);
    Sum_Cross_pol_meas(index)=mean(Pattern_genlikRoll0(:)-Pattern_genlikRoll90(:));
    [~,~,~,SLL,~,~ ] = findpeaks2D( SUM.Roll0_Pattern_genlik,SUM.Az_ang,SUM.El_ang );
    Sum_SLL_meas(index)=SLL;

	maxsumlevel(index)=max(max(Pattern_genlikRoll0));

    PatternHPBW=interp2(SUM.Az_ang,SUM.El_ang,SUM.Roll0_Pattern_genlik,Az_ang_interp,El_ang_interp);
    [C1,I1]=max(PatternHPBW);
    [~,I2]=max(C1);
    PatternHPBW(I1(I2),I2);
    Az_ang0=Az_ang_interp(I1(I2),I2);El_ang0=El_ang_interp(I1(I2),I2);
    Az_ang_interp_new=Az_ang2+(90-Az_ang0);
    El_ang_interp_new=El_ang2+(90-El_ang0);
    PatternHPBWAz=interp2(Az_ang_interp_new,El_ang_interp_new,PatternHPBW,Az_ang2,90);
    PatternHPBWEl=interp2(Az_ang_interp_new,El_ang_interp_new,PatternHPBW,90,El_ang2);
    [ HPBWaz] = FindBW(PatternHPBWAz, 3, 0.01, 0.01);
    [ HPBWel] = FindBW(PatternHPBWEl, 3, 0.01, 0.01);
    Sum_HPBWaz_meas(index)=HPBWaz;
    Sum_HPBWel_meas(index)=HPBWel;
    subplot(3,2,1);hold all
    plot(Az_ang2,PatternHPBWAz-max(PatternHPBWAz))
    title('Sum Azimuth Pattern');box on;grid on
    subplot(3,2,2);hold all
    plot(Az_ang2,PatternHPBWEl-max(PatternHPBWEl))
    title('Sum Elevation Pattern');box on;grid on
    
%% SGH Anteni
    Dosya_adi=['C:\Users\ardaaribas\Desktop\SN4\AKBABA_AB-7958-0082_SGH_Frek' char(ii)];
    Dosya_adi(strfind(Dosya_adi,'.'))='_';
    CROSSUM=load(Dosya_adi);
    Pattern_genlikRoll0=interp2(CROSSUM.Az_ang,CROSSUM.El_ang,CROSSUM.Roll0_Pattern_genlik,Az_ang1,El_ang1);
    Pattern_genlikRoll90=interp2(CROSSUM.Az_ang,CROSSUM.El_ang,CROSSUM.Roll90_Pattern_genlik,Az_ang1,El_ang1);
    SGH_Cross_pol_meas(index)=mean(Pattern_genlikRoll0(:)-Pattern_genlikRoll90(:));
    [~,~,~,SLL,~,~ ] = findpeaks2D( CROSSUM.Roll0_Pattern_genlik,CROSSUM.Az_ang,CROSSUM.El_ang );
    SGH_SLL_meas(index)=SLL;

    PatternHPBW=interp2(CROSSUM.Az_ang,CROSSUM.El_ang,CROSSUM.Roll0_Pattern_genlik,Az_ang_interp,El_ang_interp);
    [C1,I1]=max(PatternHPBW);
    [~,I2]=max(C1);

	maxsghlevel(index)=max(max(Pattern_genlikRoll0));

%% DIFF-1 PORTU
    Dosya_adi=['C:\Users\ardaaribas\Desktop\SN4\AKBABA_AB-7958-0082_DIFF1_Frek' char(ii)];
    Dosya_adi(strfind(Dosya_adi,'.'))='_';
    DIFF1=load(Dosya_adi);
    Pattern_genlikRoll0=interp2(DIFF1.Az_ang,DIFF1.El_ang,DIFF1.Roll0_Pattern_genlik,Az_ang1,El_ang1);
    Pattern_genlikRoll90=interp2(DIFF1.Az_ang,DIFF1.El_ang,DIFF1.Roll90_Pattern_genlik,Az_ang1,El_ang1);
    Diff1_Cross_pol_meas(index)=mean(Pattern_genlikRoll0(:)-Pattern_genlikRoll90(:));

    maxdiff1level(index)=max(max(Pattern_genlikRoll0));

%% DIFF-2 PORTU
    Dosya_adi=['C:\Users\ardaaribas\Desktop\SN4\AKBABA_AB-7958-0082_DIFF2_Frek' char(ii)];
    Dosya_adi(strfind(Dosya_adi,'.'))='_';
    DIFF2=load(Dosya_adi);
    Pattern_genlikRoll0=interp2(DIFF2.Az_ang,DIFF2.El_ang,DIFF2.Roll0_Pattern_genlik,Az_ang1,El_ang1);
    Pattern_genlikRoll90=interp2(DIFF2.Az_ang,DIFF2.El_ang,DIFF2.Roll90_Pattern_genlik,Az_ang1,El_ang1);
    Diff2_Cross_pol_meas(index)=mean(Pattern_genlikRoll0(:)-Pattern_genlikRoll90(:));

    maxdiff2level(index)=max(max(Pattern_genlikRoll0));

%% SLB PORTU
    Dosya_adi=['C:\Users\ardaaribas\Desktop\SN4\AKBABA_AB-7958-0082_SLB_Frek' char(ii)]; 
    Dosya_adi(strfind(Dosya_adi,'.'))='_';
    SLB=load(Dosya_adi);
    Pattern_genlikRoll0=interp2(SLB.Az_ang,SLB.El_ang,SLB.Roll0_Pattern_genlik,Az_ang1,El_ang1);
    Pattern_genlikRoll90=interp2(SLB.Az_ang,SLB.El_ang,SLB.Roll90_Pattern_genlik,Az_ang1,El_ang1);
    SLB_Cross_pol_meas(index)=mean(Pattern_genlikRoll0(:)-Pattern_genlikRoll90(:));

    maxslblevel(index)=max(max(Pattern_genlikRoll0));
	
    PatternTdBBW=interp2(SLB.Az_ang,SLB.El_ang,SLB.Roll0_Pattern_genlik,Az_ang_interp2,El_ang_interp2);[C1,I1]=max(PatternTdBBW);[~,I2]=max(C1);PatternTdBBW(I1(I2),I2);
    Az_ang0=Az_ang_interp2(I1(I2),I2);El_ang0=El_ang_interp2(I1(I2),I2);
    Az_ang_interp_new=Az_ang3+(90-Az_ang0);
    El_ang_interp_new=El_ang3+(90-El_ang0);
    PatternTdBBWAz=interp2(Az_ang_interp_new,El_ang_interp_new,PatternTdBBW,Az_ang3,90);
    PatternTdBBWEl=interp2(Az_ang_interp_new,El_ang_interp_new,PatternTdBBW,90,El_ang3);
    [ TdBBWaz] = FindBW(PatternTdBBWAz, 10, 0.01, 0.01);
    [ TdBBWel] = FindBW(PatternTdBBWEl, 10, 0.01, 0.01);
    SLB_TdBBWaz_meas(index)=TdBBWaz;
    SLB_TdBBWel_meas(index)=TdBBWel;
    subplot(3,2,5);hold all
    plot(Az_ang3,PatternTdBBWAz-max(PatternTdBBWAz))
    title('SLB Azimuth Pattern');box on;grid on
    subplot(3,2,6);hold all
    plot(Az_ang3,PatternTdBBWEl-max(PatternTdBBWEl))
    title('SLB Elevation Pattern');box on;grid on

    index=index+1;
    
end

Sum_Cross_pol_meas
SGH_Cross_pol_meas
Diff1_Cross_pol_meas
Diff2_Cross_pol_meas
SLB_Cross_pol_meas
Sum_SLL_meas
SGH_SLL_meas
Sum_HPBWaz_meas
Sum_HPBWel_meas
SGH_HPBWaz_meas
SGH_HPBWel_meas
SLB_TdBBWaz_meas
SLB_TdBBWel_meas

mean(Sum_SLL_meas)
mean(SGH_SLL_meas)

SumGain=maxsumlevel-maxsghlevel+SGHSpline;
Diff1Gain=maxdiff1level-maxsghlevel+SGHSpline;
Diff2Gain=maxdiff2level-maxsghlevel+SGHSpline;
SLBGain=maxslblevel-maxsghlevel+SGHSpline;

%% Sonuc Raporu Olusturma
scriptName = mfilename('fullpath');
scriptFolder = fileparts(scriptName);
textFileName = 'NSI_OruntuOlcum_Analiz_AB-7958-0082_SN4';
textFilepath = fullfile(scriptFolder, textFileName);
fileID = fopen([textFilepath '.txt'], 'w');

OlcumFrekans=34.4e9:300e6:35.6e9;

%% Sum_Cross_pol_meas
fprintf(fileID, '////////////////////Sum_Cross_pol_meas////////////////////\n\n');
fprintf(fileID, 'Frekans     Ölçüm       Limit   GEÇTÝ/KALDI\n');

for i = 1:length(OlcumFrekans)
            if Sum_Cross_pol_meas(i) >= 19
                
                fprintf(fileID, '%.2f GHz | %.3f dB | 19 dB | GEÇTÝ\n', OlcumFrekans(i)/1e9, Sum_Cross_pol_meas(i));
            else
                fprintf(fileID, '%.2f GHz | %.3f dB | 19 dB | KALDI\n', OlcumFrekans(i)/1e9, Sum_Cross_pol_meas(i));
            end
end
            fprintf(fileID, '\n\n');

%% Diff1_Cross_pol_meas
fprintf(fileID, '////////////////////Diff1_Cross_pol_meas////////////////////\n\n');
fprintf(fileID, 'Frekans     Ölçüm       Limit   GEÇTÝ/KALDI\n');

for i = 1:length(OlcumFrekans)
            if Diff1_Cross_pol_meas >= 8.3
                fprintf(fileID, '%.2f GHz | %.3f dB | 8.3 dB | GEÇTÝ\n', OlcumFrekans(i)/1e9, Diff1_Cross_pol_meas(i));
            else
                fprintf(fileID, '%.2f GHz | %.3f dB | 8.3 dB | KALDI\n', OlcumFrekans(i)/1e9, Diff1_Cross_pol_meas(i));
            end
end
            fprintf(fileID, '\n\n');

%% Diff2_Cross_pol_meas
fprintf(fileID, '////////////////////Diff2_Cross_pol_meas////////////////////\n\n');
fprintf(fileID, 'Frekans     Ölçüm       Limit   GEÇTÝ/KALDI\n');

for i = 1:length(OlcumFrekans)
            if Diff2_Cross_pol_meas >= 10.4
                fprintf(fileID, '%.2f GHz | %.3f dB | 10.4 dB | GEÇTÝ\n', OlcumFrekans(i)/1e9, Diff2_Cross_pol_meas(i));
            else
                fprintf(fileID, '%.2f GHz | %.3f dB | 10.4 dB | KALDI\n', OlcumFrekans(i)/1e9, Diff2_Cross_pol_meas(i));
            end
end
            fprintf(fileID, '\n\n');

%% Sum_SLL_meas
fprintf(fileID, '////////////////////Sum_SLL_meas////////////////////\n\n');
fprintf(fileID, 'Frekans     Ölçüm\n');

for i = 1:length(OlcumFrekans)
            if Sum_SLL_meas <= -13
                fprintf(fileID, '%.2f GHz | %.3f dB\n', OlcumFrekans(i)/1e9, Sum_SLL_meas(i));
            else
                fprintf(fileID, '%.2f GHz | %.3f dB\n', OlcumFrekans(i)/1e9, Sum_SLL_meas(i));
            end
end
            fprintf(fileID, '\n\n');

%% mean(Sum_SLL_meas)       
            if mean(Sum_SLL_meas) <= -13
                fprintf(fileID, 'Sum_SLL_meas Ortalamasý: %.3f dB GEÇTÝ | Limit -13 dB\n', mean(Sum_SLL_meas));
            else
                fprintf(fileID, 'Sum_SLL_meas Ortalamasý: %.3f dB KALDI | Limit -13 dB\n', mean(Sum_SLL_meas));
            end
            fprintf(fileID, '\n\n');
           
%% Sum_HPBWaz_meas
fprintf(fileID, '////////////////////Sum_HPBWaz_meas////////////////////\n\n');
fprintf(fileID, 'Frekans     Ölçüm          Limit        GEÇTÝ/KALDI\n');


for i = 1:length(OlcumFrekans)
            if Sum_HPBWaz_meas <= 5.3
                fprintf(fileID, '%.2f GHz | %.3f derece | 5.3 derece | GEÇTÝ\n', OlcumFrekans(i)/1e9, Sum_HPBWaz_meas(i));
            else
                fprintf(fileID, '%.2f GHz | %.3f derece | 5.3 derece | KALDI\n', OlcumFrekans(i)/1e9, Sum_HPBWaz_meas(i));
            end
end
            fprintf(fileID, '\n\n');

%% Sum_HPBWel_meas
fprintf(fileID, '////////////////////Sum_HPBWel_meas////////////////////\n\n');
fprintf(fileID, 'Frekans     Ölçüm          Limit        GEÇTÝ/KALDI\n');

for i = 1:length(OlcumFrekans)
            if Sum_HPBWel_meas <= 5.3
                fprintf(fileID, '%.2f GHz | %.3f derece | 5.3 derece | GEÇTÝ\n', OlcumFrekans(i)/1e9, Sum_HPBWel_meas(i));
            else
                fprintf(fileID, '%.2f GHz | %.3f derece | 5.3 derece | KALDI\n', OlcumFrekans(i)/1e9, Sum_HPBWel_meas(i));
            end
end
            fprintf(fileID, '\n\n');

%% SLB_TdBBWaz_meas  
fprintf(fileID, '////////////////////SLB_TdBBWaz_meas////////////////////\n\n');
fprintf(fileID, 'Frekans     Ölçüm          Limit        GEÇTÝ/KALDI\n');

for i = 1:length(OlcumFrekans)
            if mean(SLB_TdBBWaz_meas) >= 55
                fprintf(fileID, '%.2f GHz | %.3f derece | 55 derece | GEÇTÝ\n', OlcumFrekans(i)/1e9, SLB_TdBBWaz_meas(i));
            else
                fprintf(fileID, '%.2f GHz | %.3f derece | 55 derece | KALDI\n', OlcumFrekans(i)/1e9, SLB_TdBBWaz_meas(i));
            end
end
            fprintf(fileID, '\n\n');

%% SLB_TdBBWel_meas
fprintf(fileID, '////////////////////SLB_TdBBWel_meas////////////////////\n\n');
fprintf(fileID, 'Frekans     Ölçüm          Limit        GEÇTÝ/KALDI\n');

for i = 1:length(OlcumFrekans)
            if mean(SLB_TdBBWel_meas) >= 55
                fprintf(fileID, '%.2f GHz | %.3f derece | 55 derece | GEÇTÝ\n', OlcumFrekans(i)/1e9, SLB_TdBBWel_meas(i));
            else
                fprintf(fileID, '%.2f GHz | %.3f derece | 55 derece | KALDI\n', OlcumFrekans(i)/1e9, SLB_TdBBWel_meas(i));
            end
end

%% Sum Gain_meas
fprintf(fileID, '////////////////////SUM_Gain_meas////////////////////\n\n');
fprintf(fileID, 'Frekans     Ölçüm          Limit        GEÇTÝ/KALDI\n');

for i = 1:length(OlcumFrekans)
            if (SumGain(i)) >= 26
                fprintf(fileID, '%.2f GHz | %.3f dB | 26 dB | GEÇTÝ\n', OlcumFrekans(i)/1e9, SumGain(i));
            else
                fprintf(fileID, '%.2f GHz | %.3f dB | 26 dB | KALDI\n', OlcumFrekans(i)/1e9, SumGain(i));
            end
end

%% Diff1 Gain_meas
fprintf(fileID, '////////////////////Diff1_Gain_meas////////////////////\n\n');
fprintf(fileID, 'Frekans     Ölçüm          Limit        GEÇTÝ/KALDI\n');

for i = 1:length(OlcumFrekans)
            if (Diff1Gain(i)) >= 20
                fprintf(fileID, '%.2f GHz | %.3f dB | 20 dB | GEÇTÝ\n', OlcumFrekans(i)/1e9, Diff1Gain(i));
            else
                fprintf(fileID, '%.2f GHz | %.3f dB | 20 dB | KALDI\n', OlcumFrekans(i)/1e9, Diff1Gain(i));
            end
end

%% Diff2 Gain_meas
fprintf(fileID, '////////////////////Diff2_Gain_meas////////////////////\n\n');
fprintf(fileID, 'Frekans     Ölçüm          Limit        GEÇTÝ/KALDI\n');

for i = 1:length(OlcumFrekans)
            if (Diff2Gain(i)) >= 20
                fprintf(fileID, '%.2f GHz | %.3f dB | 20 dB | GEÇTÝ\n', OlcumFrekans(i)/1e9, Diff2Gain(i));
            else
                fprintf(fileID, '%.2f GHz | %.3f dB | 20 dB | KALDI\n', OlcumFrekans(i)/1e9, Diff2Gain(i));
            end
end

%% SLB Gain_meas
fprintf(fileID, '////////////////////SLB_Gain_meas////////////////////\n\n');
fprintf(fileID, 'Frekans     Ölçüm          Limit        GEÇTÝ/KALDI\n');

for i = 1:length(OlcumFrekans)
            if (SLBGain(i)) >= 10.5
                fprintf(fileID, '%.2f GHz | %.3f dB | 10.5 dB | GEÇTÝ\n', OlcumFrekans(i)/1e9, SLBGain(i));
            else
                fprintf(fileID, '%.2f GHz | %.3f dB | 10.5 dB | KALDI\n', OlcumFrekans(i)/1e9, SLBGain(i));
            end
end


fclose(fileID);
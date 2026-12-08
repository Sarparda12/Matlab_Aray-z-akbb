clear all
close all
clc

Dosya_adiArray={'AKBABA_AB-7958-0082_SUM_Frek';'AKBABA_AB-7958-0082_SLB_Frek';'AKBABA_AB-7958-0082_DIFF1_Frek';'AKBABA_AB-7958-0082_DIFF2_Frek';'AKBABA_AB-7958-0082_SGH_Frek'};

isimlen=size(Dosya_adiArray);
for isim=1:isimlen(1)
% h3=waitbar(0,'Lütfen bekleyiniz...');

a=0;
tic
for ii={'34.4' '34.7' '35' '35.3' '35.6'}
    [Az_ang,El_ang]=meshgrid(0:0.1:180,0:0.1:180);
    cutmax=size(Az_ang,2);
    RC=[81:1801:3243681; zeros(1,1801); 1881:1801:3243681; (3+zeros(1,1801))]';
    Roll0_Pattern_genlik=zeros(size(Az_ang));
    Roll0_Pol_Pattern_faz=zeros(size(Az_ang));
    Dosya_adi=[char(Dosya_adiArray(isim)) char(ii) '']
    filename=['C:\Users\ardaaribas\Desktop\SN4\' num2str(Dosya_adi) '.txt']
%     h1=waitbar(0,'Lütfen bekleyiniz...');
    parfor cut=1:cutmax
        temp=dlmread(filename,'',RC(cut,:));
        Roll0_Pattern_genlik(:,cut)=temp(:,3)';
        Roll0_Pol_Pattern_faz(:,cut)=temp(:,4)';
%         RC=RC+[1809 0 1809 0];
%         waitbar(cut/cutmax,h1,sprintf('Tamamlanma: %d%%',(cut/cutmax)*100));
    end
    a
%     close(h1);
    RC=[3243684:1801:6487284; zeros(1,1801); 3245484:1801:6487284; (3+zeros(1,1801))]';
    Roll90_Pattern_genlik=zeros(size(Az_ang));
    Roll90_Pol_Pattern_faz=zeros(size(Az_ang));
%     h2=waitbar(0,'Lütfen bekleyiniz...');
    parfor cut=1:cutmax
        temp=dlmread(filename,'',RC(cut,:));
        Roll90_Pattern_genlik(:,cut)=temp(:,3)';
        Roll90_Pol_Pattern_faz(:,cut)=temp(:,4)';
%         RC=RC+[1809 0 1809 0];
%         waitbar(cut/cutmax,h2,sprintf('Tamamlanma: %d%%',(cut/cutmax)*100));
    end
%     close(h2);
%     waitbar(a/5,h3,sprintf('Tamamlanma: %d%%',(a/5)*100));
%     a=a+1;
    ii
    Dosya_adi(strfind(Dosya_adi,'.'))='_';
    save(Dosya_adi,'Az_ang','El_ang','Roll0_Pattern_genlik','Roll0_Pol_Pattern_faz','Roll90_Pattern_genlik','Roll90_Pol_Pattern_faz')
end
toc
end
% close(h3);

% figure
% surf(Az_ang,El_ang,Roll0_Pattern_genlik,'edgealpha',0)
% title('Dikey Polarizasyon Patterni (dB)')
% xlabel('Yanca (derece)')
% ylabel('Yükseliþ (derece)')
% view([0 90])



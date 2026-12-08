function [Peaks, theta_vals,phi_vals,SLL,SLL_theta,SLL_phi ] = findpeaks2D( AF_dB,theta,phi )
%UNTÝTLED Summary of this function goes here
%   Detailed explanation goes here

AF_dB1=circshift(AF_dB,1,1);
AF_dB1(1,:)=AF_dB1(2,:);

AF_dB11=circshift(AF_dB1,1,2);
AF_dB11(:,1)=AF_dB11(:,2);

AF_dB111=circshift(AF_dB1,-1,2);
AF_dB111(:,end)=AF_dB111(:,end-1);

AF_dB2=circshift(AF_dB,-1,1);
AF_dB2(end,:)=AF_dB2(end-1,:);

AF_dB22=circshift(AF_dB2,1,2);
AF_dB22(:,1)=AF_dB22(:,2);

AF_dB222=circshift(AF_dB2,-1,2);
AF_dB222(:,end)=AF_dB222(:,end-1);

AF_dB3=circshift(AF_dB,1,2);
AF_dB3(:,1)=AF_dB3(:,2);
AF_dB4=circshift(AF_dB,-1,2);
AF_dB4(:,end)=AF_dB4(:,end-1);

pks1=sign(sign(AF_dB-AF_dB1)+1).*sign(sign(AF_dB-AF_dB2)+1).*sign(sign(AF_dB-AF_dB3)+1).*sign(sign(AF_dB-AF_dB4)+1).*sign(sign(AF_dB-AF_dB11)+1).*sign(sign(AF_dB-AF_dB111)+1).*sign(sign(AF_dB-AF_dB22)+1).*sign(sign(AF_dB-AF_dB222)+1);
pks2=pks1(:);
locs=find(pks2);

AF_dB1=AF_dB(:);
theta1=theta(:);
phi1=phi(:);
theta_vals1=theta1(locs);
phi_vals1=phi1(locs);
Peaks1=AF_dB1(locs);

[Peaks,I1]=sort(Peaks1,'descend');
theta_vals=theta_vals1(I1);
phi_vals=phi_vals1(I1);
if Peaks(2)~=Peaks(1)
    SLL=Peaks(2)-Peaks(1);
    SLL_theta=theta_vals(2);
    SLL_phi=phi_vals(2);
else
    Flag=1;
    index=2;
    while Flag==1
        if abs(Peaks(index)-Peaks(index-1))>0.01
                SLL=Peaks(index)-Peaks(index-1);
                SLL_theta=theta_vals(index);
                SLL_phi=phi_vals(index);
                Flag=0;
        elseif (index==size(Peaks,1))&&(Flag==1)
                SLL=NaN;
                SLL_theta=NaN;
                SLL_phi=NaN;
                Flag=0;
        end
        index=index+1;
    end
end

end


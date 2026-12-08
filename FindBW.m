function [BW]=FindBW(AF,LEVEL,TOL,RES)

    AF=AF-max(AF);
    [~,ind] = max(AF);
    N = length(AF);

    cnt_RIGHT=0;
    while (ind+cnt_RIGHT < N) && (AF(ind+cnt_RIGHT) > -LEVEL-TOL)
        cnt_RIGHT=cnt_RIGHT+1;
    end
    
    cnt_LEFT=0;
    while (ind-cnt_LEFT > 1) && (AF(ind-cnt_LEFT) > -LEVEL-TOL)
        cnt_LEFT=cnt_LEFT+1;
    end
    
    BW=(cnt_RIGHT+cnt_LEFT)*RES;
end
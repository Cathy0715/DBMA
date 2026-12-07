function [NSE,EF,EV,ET,RMSE] = ErrAna1(OO,AA,N)
    %% function   DETERMINISTIC EVALUATION 
    %% input   AA  Simulation;
    %% INPUT   OO  Observation
    %% output  NSE Nash-Sutcliffe efficiency coefficient;
    %%         EF  Error at Peak,%;
    %%         EV  Error of the amount;
    %% %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%≤Œ ˝…Ë÷√
    for i=1:N
        EO=mean(OO(1:N));   
    end;
    EO=mean(OO(1:N));
    NSE=1-sum((AA(1:N)-OO(1:N)).^2)/sum((OO(1:N)-EO).^2);
    EF=(max(AA(1:N))-max(OO(1:N)))/max(OO(1:N))*100;
    EV=(sum(AA(1:N))-AA(1)-AA(N)-sum(OO(1:N))+OO(1)+OO(N))/(sum(OO(1:N))-OO(1)-OO(N))*100;
    RR=min(min(corrcoef(AA(1:N),OO(1:N))));
    T1=find(OO==max(OO));    T2=find(AA==max(AA));
    ET=min(T2-T1);
    RMSE=sqrt(sum((AA - OO).^2) / numel(OO));

    
    
   
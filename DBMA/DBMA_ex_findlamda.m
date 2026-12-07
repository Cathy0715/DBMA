%% %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%% %%
%%                                                                       %%
%% DDDDDD   BBBBBB   MM   MM    AAA                                      %%
%% DD   DD  BB   BB  MMM MMM   AA AA                                     %%
%% DD   DD  BB   BB  MM M MM  AA   AA                                    %%
%% DD   DD  BBBBBB   MM   MM  AAAAAAA                                    %%
%% DD   DD  BB   BB  MM   MM  AA   AA                                    %%
%% DD   DD  BB   BB  MM   MM  AA   AA                                    %%
%% DDDDDD   BBBBBB   MM   MM  AA   AA                                    %%
%%                                                                       %%
%% %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%% %%
%% Search DBMA lamda values for the example data set.                    %%
%%                                                                       %%
%% %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%% %%
%% SYNOPSIS: DBMA_ex_findlamda                                           %%
%% TYPE: SCRIPT                                                          %%
%% FILE: DBMA_ex_findlamda.m                                             %%
%% OUTPUTS: see save statements in the script.                           %%
%%                                                                       %%
%% %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%% %%

clear
clc

%% Read calculated BMA information and data
scriptFolder = fileparts(mfilename('fullpath'));
targetFolder = fullfile(scriptFolder, 'Leaf');
matFiles = dir(fullfile(targetFolder, 'cal_line.mat'));
allData = struct();
for i = 1:length(matFiles)
    filePath = fullfile(matFiles(i).folder, matFiles(i).name);
    load(filePath);
end

%% NOW DEFINE EVALUATION DATA
D_eval1 = S(idx_eval(1:end/2),[1:8]); y_eval1 = S(idx_eval(1:end/2),9);
D_eval2 = S(idx_eval((end/2+1):end),[1:8]); y_eval2 = S(idx_eval((end/2+1):end),9);
D_evali=D_eval1;y_evali=y_eval1;

% %% NOW CALCULATE PREDICTION FOR EVALUATION PERIOD
XX(:,1)=[0.95:-0.05:0.05]*100;
tableDi=zeros(13,10);
% a=0;b=0;
for ij=1:10
    ii=(ij-1)*0.1;
    valD = MOD_DBMA_line (D_evali , y_evali , options , a , b , output ,ii);
    [ls1, ls2]=size(valD.pred);
    SBC=valD.coverage';
    CRCB=1-sum((SBC-XX).^2)/sum((XX-mean(XX)).^2);
    BBA=[];BBB=[];
    kk1=1;kk2=ls2;
    BBA=valD.pred;
    BBO=y_evali;
    for i=1:(kk2/2)
       BBB(:,1)= BBA(:,kk1);
       BBB(:,2)= BBA(:,kk2);
       DII=abs(BBB(:,2)-BBB(:,1))./BBO;
       DIE(i)=mean(DII, 'omitnan');
       kk1=kk1+1; kk2=kk2-1;
    end
    tableDi(:,ij) = [ valD.mQS valD.mLS valD.mSS valD.mCRPS valD.mES ...
            valD.mRLBL_anal  valD.loglik ...
            valD.RMSE valD.R2 valD.KGE CRCB mean(DIE) ii]';
end
%% save results
scriptFolder = fileparts(mfilename('fullpath'));
saveFolder = fullfile(scriptFolder, 'Leaf');
fileName = 'evaline_ex_Findlamda.mat';
filePath = fullfile(saveFolder, fileName);
save(filePath);

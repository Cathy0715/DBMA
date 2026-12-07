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
%% Evaluate DBMA for the example data set with fixed lamda.              %%
%%                                                                       %%
%% %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%% %%
%% SYNOPSIS: DBMA_ex_line                                                %%
%% TYPE: SCRIPT                                                          %%
%% FILE: DBMA_ex_line.m                                                  %%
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

D_eval1 = S(idx_eval(1:end/2),[1:8]); y_eval1 = S(idx_eval(1:end/2),9);
D_eval2 = S(idx_eval((end/2+1):end),[1:8]); y_eval2 = S(idx_eval((end/2+1):end),9);
D_evali=D_eval2;y_evali=y_eval2;

% %% NOW CALCULATE PREDICTION FOR EVALUATION PERIOD
XX(:,1)=[0.95:-0.05:0.05]*100;
tableDi=zeros(13,1);
    LAMDA=0.2;
    valD = MOD_DBMA_line (D_evali , y_evali , options , a , b , output ,LAMDA);
    valD=postplot_DBMA(D_evali , y_evali , options ,valD);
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

    % Store information
    tableDi(:,1) = [ valD.mQS valD.mLS valD.mSS valD.mCRPS valD.mES ...
            valD.mRLBL_anal  valD.loglik ...
            valD.RMSE valD.R2 valD.KGE CRCB mean(DIE) LAMDA]';

    S4=[valD.QS,valD.LS,valD.SS,valD.CRPS];

    table_res_evalD = [ valD.mQS valD.mLS valD.mSS valD.mCRPS valD.mES ...
            valD.mRLBL_anal valD.mCv_anal ...
            valD.coverage(1)/100 valD.spread(1) valD.loglik ...
            valD.RMSE valD.R2 valD.KGE CRCB DIEE valD.HH valD.alpha1]';
%% save results
scriptFolder = fileparts(mfilename('fullpath'));
saveFolder = fullfile(scriptFolder, 'Leaf');
fileName = 'evaD_leaf_line2_LAMDA02.mat';          % need manual change
filePath = fullfile(saveFolder, fileName);
save(filePath);

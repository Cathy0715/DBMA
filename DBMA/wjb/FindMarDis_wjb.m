%% %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%% %%
%% Test marginal distributions for the WJB data set.                      %%
%%                                                                       %%
%% %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%% %%
%% SYNOPSIS: FindMarDis_wjb                                              %%
%% TYPE: SCRIPT                                                          %%
%% FILE: FindMarDis_wjb.m                                                %%
%% OUTPUTS: see save statements in the script.                           %%
%% PORTABLE: all paths are derived from this file via mfilename.         %%
%%   HERE    = <this file's folder>            (Modules and Data3/DBMA/wjb)
%%   DBM     = parent of HERE                  (Modules and Data3/DBMA)
%%   MODULES = parent of DBM                   (Modules and Data3)
%% %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%% %%

clc
clear

HERE    = fileparts(mfilename('fullpath'));
DBM     = fileparts(HERE);
MODULES = fileparts(DBM);
addpath(genpath(MODULES));

%% DEFINE MODEL AVERAGING METHOD
method = 'bma';             % 'ewa'/'bga'/'aica'/'bica'/'gra'/'bma'/'mma'/'mma-s'

%% FIXED SETTINGS
options.alpha = [0.05 0.1];    % significance levels: 1-alpha conf/pred intervals of BMA model
options.print = 'no';                   % print output (figures, tables) to screen
options.CPU = 'yes';                    % efficient CPU implementation

%% NOW LOAD DATA
S = load(fullfile(DBM,'dataQwjb.txt'));  % daily discharge forecasts (mm/day) of models and verifying data
idx_cal = 1:1:5479;         % start/end training period
idx_eval = 5480:7670;       % evaluation period
%% DEFINE ENSEMBLE AND VECTOR OF VERIFYING OBSERVATIONS
D = S(idx_cal,1:9); y_cal = S(idx_cal,10); D_eval = S(idx_eval,1:9); y_eval = S(idx_eval,10);
%% APPLY LINEAR BIAS CORRECTION TO ENSEMBLE ( UP TO USER )
D_cal=D; %% BIAS CORRECTION IS NOT USED IN WJB
a_LB = []; b_LB = [];        % unused when which_period = 'training'
% [ D_cal1 , a_LB , b_LB ] = Bias_correction ( D , y_cal );
%% BMA CONDITIONAL DISTRIBUTIONS TO BE USED
PDF = {'normal', ...        % Normal distribution
    'lognormal', ...        % Lognormal distribution
    'gen_normal', ...       % Generalized normal distribution
    'tnormal', ...          % Truncated normal distribution
    'gamma', ...            % Gamma distribution
    'gev', ...              % Generalized Pareto distribution
    'gpareto'};             % Generalized extreme value distribution
V = {'1','2','3','4'};      % homoscedastic variance; group: '1' ; single: '2'
                            % heteroscedastic variance; group: '4' ; single: '3'

%% BMA -> CONDITIONAL DISTRIBUTION NEEDS TO BE DEFINED
options.TAU = '2';          % Gen. normal: different tau each ensemble member
                            % Gen. Pareto: different xi (shape) par. each ensemble member
                            % Gen. extreme value: different xi (shape) par. each ensemble member
which_period = 'training'; %'evaluation'; % 'training';
names_pdf = {'1: normal: const group',...
    '2: lnormal: const group', ...
    '3: gnormal: const group', ...
    '4: tnormal: const group', ...
    '5: gamma: const group', ...
    '6: gev: const group', ...
    '7: gp: const group', ...
    '8: normal: const ind',...
    '9: lnormal: const ind', ...
    '10: gnormal: const ind', ...
    '11: tnormal: const ind', ...
    '12: gamma: const ind', ...
    '13: gev: const ind', ...
    '14: gp: const ind', ...
    '15: normal: nonconst group',...
    '16: lnormal: nonconst group', ...
    '17: gnormal: nonconst group', ...
    '18: tnormal: nonconst group', ...
    '19: gamma: nonconst group', ...
    '20: gev: nonconst group', ...
    '21: gp: nonconst group', ...
    '22: normal: nonconst ind',...
    '23: lnormal: nonconst ind', ...
    '24: gnormal: nonconst ind', ...
    '25: tnormal: nonconst ind', ...
    '26: gamma: nonconst ind', ...
    '27: gev: nonconst ind', ...
    '28: gp: nonconst ind'};

%% INITIALIZE VARIABLES/OUTPUT ARRAYS
nV = numel(V); nPDF = numel(PDF);
switch which_period
    case 'training'
        nY = numel(y_cal);
    case 'evaluation'
        nY = numel(y_eval);
end
[cal,val] = deal(cell(1,nV*nPDF));
% Prepare to run in parallel
ct = 1; VPDF = cell(nV*nPDF,2);
for i = 1:nV
    for j = 1:nPDF
        VPDF(ct,1:2) = [V(i) , PDF(j)];
        ct = ct + 1;
    end
end

%% Now do BMA method for all combinations of variances/conditional PDFs
parfor ii = 1:nV*nPDF
    % Call function below - parallel implementation
    [cal{ii},beta{ii},AR{ii},table_res_cal(:,ii),val{ii},table_res_val(:,ii)] = ...
        parallel_script(ii,VPDF(ii,:),method,D_cal,y_cal,options,...
        which_period,a_LB,b_LB,D_eval,y_eval);
end
%% save results
fileName = 'wjb_all.mat';
filePath = fullfile(HERE, fileName);
save(filePath);

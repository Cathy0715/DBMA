%% %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%% %%
%%                                                                       %%
%%  CCCCC   OOOOO  PPPPPP   BBBBBB   MM   MM    AAA                     %%
%% CC   CC OO   OO PP   PP  BB   BB  MMM MMM   AA AA                    %%
%% CC      OO   OO PPPPPP   BBBBBB   MM M MM  AA   AA                   %%
%% CC   CC OO   OO PP       BB   BB  MM   MM  AAAAAAA                   %%
%%  CCCCC   OOOOO  PP       BBBBBB   MM   MM  AA   AA                   %%
%%                                                                       %%
%% %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%% %%
%% Run COPBMA for WJB data after the copula family has been determined.  %%
%%                                                                       %%
%% SYNOPSIS: run_COPBMA_fixed_copula                                     %%
%%                                                                       %%
%% OUTPUTS: COPBMA_fixed_copula_results.mat                              %%
%%          COPBMA_cal_crc_5to95.mat                                     %%
%%                                                                       %%
%% %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%% %%

clc
clear

scriptFolder = fileparts(mfilename('fullpath'));
addpath(scriptFolder);

%% DEFINE MODEL AVERAGING METHOD
method = 'copbma';                  % Copula-embedded Bayesian model averaging

%% FIXED SETTINGS
options.alpha = 0.05:0.05:0.95;    % significance levels: 1-alpha intervals
options.print = 'yes';             % print output to screen
options.grid_size = 1000;          % grid points for numerical integration
options.maxiter = 1000;            % maximum EM iterations
options.tol = 1e-8;                % EM convergence tolerance

%% NOW LOAD DATA
S = load(fullfile(scriptFolder, 'dataQwjb.txt'));   % forecasts and observations

idx_cal = 1:5479;                                  % calibration period
idx_eval = 5480:7670;                              % evaluation period
nY_operating = floor(numel(idx_eval)/2);
idx_operating = idx_eval(1:nY_operating);          % first half of evaluation period
idx_testing = idx_eval(nY_operating+1:end);        % second half of evaluation period

%% DEFINE ENSEMBLE AND VECTOR OF VERIFYING OBSERVATIONS
D = S(idx_cal, 1:9);
y_cal = S(idx_cal, 10);
D_eval = S(idx_eval, 1:9);
y_eval = S(idx_eval, 10);
D_operating = S(idx_operating, 1:9);
y_operating = S(idx_operating, 10);
D_testing = S(idx_testing, 1:9);
y_testing = S(idx_testing, 10);

%% COPBMA MARGINAL DISTRIBUTION TO BE USED
options.marginal = 'gen_normal';       % generalized-normal marginal distribution

%% COPBMA -> COPULA FUNCTION NEEDS TO BE DEFINED
fixed_copula = 't';                    % selected by run_COPBMA_auto_select
options.copula = fixed_copula;
options.copula_select = 'loglik';

%% INITIALIZE VARIABLES/OUTPUT ARRAYS
options.idx_cal = idx_cal;
options.idx_eval = idx_eval;
nM = size(D,2);
nY_cal = numel(y_cal);
nY_eval = numel(y_eval);
nY_testing = numel(y_testing);

%% NOW DO COPBMA METHOD FOR THE FIXED COPULA
[cal, model] = COPBMA(S, options);
operating = COPBMA_eval(model, D_operating, y_operating, options);
testing = COPBMA_eval(model, D_testing, y_testing, options);
% KGE as a yearly average (same convention as NSE / REP / REV).
operating.KGE = compKGE_annual(y_operating, operating.Ye, S(idx_operating,11));
testing.KGE   = compKGE_annual(y_testing,   testing.Ye,   S(idx_testing,11));

coverage_target = 1 - options.alpha;

[CRC_operating, CR_cal1] = COPBMA_crc(operating, coverage_target);
[CRC_testing, CR_cal2] = COPBMA_crc(testing, coverage_target);

%% MODELAVG-STYLE COVERAGE RELIABILITY CURVE (5% TO 95%)

metrics = {'NSE';'KGE';'R1'; 'QS'; 'LS'; 'SS'; 'CRPS'; 'CRC'};
period_metrics = table(metrics, ...
    [operating.R2;operating.KGE;operating.mRLBL_anal; operating.mQS; operating.mLS; ...
    operating.mSS; operating.mCRPS; CRC_operating], ...    
    [testing.R2;testing.KGE;testing.mRLBL_anal; testing.mQS; testing.mLS; ...
    testing.mSS; testing.mCRPS; CRC_testing], ...
    'VariableNames', {'Metrics', 'Operating', 'Testing'});


%% SAVE RESULTS
saveFolder = scriptFolder;
fileName = 'COPBMA_t_copula_results.mat';
filePath = fullfile(saveFolder, fileName);

save(filePath)

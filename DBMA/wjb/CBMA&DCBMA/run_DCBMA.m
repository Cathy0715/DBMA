%% %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%% %%
%% Run DCBMA for WJB data using the fixed COPBMA t-copula result.       %%
%%                                                                       %%
%% SYNOPSIS: run_DCBMA                                                   %%
%%                                                                       %%
%% OUTPUTS: DCBMA_lamda01.mat                                            %%
%% %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%% %%

clc
clear

scriptFolder = fileparts(mfilename('fullpath'));
addpath(scriptFolder);

load(fullfile(scriptFolder, 'COPBMA_t_copula_results.mat'));

%% DEFINE DCBMA SETTINGS
options.method = 'DCBMA';
options.dynamic_threshold = 0.5;
options.lamda = 0.1;
options = DCBMA_check(S, options);

%% COPBMA BASE MODEL SETTINGS
options.marginal = 'gen_normal';
fixed_copula = 't';
options.copula = fixed_copula;
options.copula_select = 'loglik';

%% INITIALIZE VARIABLES/OUTPUT ARRAYS
nM = size(D,2);
nY_cal = numel(y_cal);
nY_eval = numel(y_eval);
nY_testing = numel(y_testing);

%% NOW DO DCBMA METHOD FOR THE FIXED COPULA
DBMAoperating = DCBMA_eval(model, D_operating, y_operating, options);
DBMAtesting = DCBMA_eval(model, D_testing, y_testing, options);
% KGE as a yearly average (same convention as NSE / REP / REV).
DBMAoperating.KGE = compKGE_annual(y_operating, DBMAoperating.Ye, S(idx_operating,11));
DBMAtesting.KGE   = compKGE_annual(y_testing,   DBMAtesting.Ye,   S(idx_testing,11));

%% MODELAVG-STYLE COVERAGE RELIABILITY CURVE
[CRC_operating, CR_cal1] = COPBMA_crc(DBMAoperating, coverage_target);
[CRC_testing, CR_cal2] = COPBMA_crc(DBMAtesting, coverage_target);

metrics = {'NSE'; 'KGE'; 'R1'; 'QS'; 'LS'; 'SS'; 'CRPS'; 'CRC'};
period_metricsDBMA = table(metrics, ...
    [DBMAoperating.R2; DBMAoperating.KGE; DBMAoperating.mRLBL_anal; ...
    DBMAoperating.mQS; DBMAoperating.mLS; DBMAoperating.mSS; ...
    DBMAoperating.mCRPS; CRC_operating], ...
    [DBMAtesting.R2; DBMAtesting.KGE; DBMAtesting.mRLBL_anal; ...
    DBMAtesting.mQS; DBMAtesting.mLS; DBMAtesting.mSS; ...
    DBMAtesting.mCRPS; CRC_testing], ...
    'VariableNames', {'Metrics', 'Operating', 'Testing'});

%% SAVE RESULTS
save(fullfile(scriptFolder, 'DCBMA_lamda01.mat'))

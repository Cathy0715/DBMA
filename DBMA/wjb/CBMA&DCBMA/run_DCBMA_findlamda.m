%% %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%% %%
%% Search DCBMA lamda values for WJB data using fixed COPBMA result.     %%
%%                                                                       %%
%% SYNOPSIS: run_DCBMA_findlamda                                         %%
%%                                                                       %%
%% OUTPUTS: DCBMA_lamda.mat                                              %%
%% %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%% %%

clc
clear

scriptFolder = fileparts(mfilename('fullpath'));
addpath(scriptFolder);

load(fullfile(scriptFolder, 'COPBMA_t_copula_results.mat'));

%% DEFINE DCBMA SETTINGS
options.method = 'DCBMA';
options.dynamic_threshold = 0.5;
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

%% SEARCH LAMDA BY OPERATING-PERIOD LOGLIKELIHOOD
lil = nan(9,1);
lamda_grid = (0.1:0.1:0.9)';

for ij = 1:numel(lamda_grid)
    options.lamda = lamda_grid(ij);
    DBMAoperating = DCBMA_eval(model, D_operating, y_operating, options);
    lil(ij) = DBMAoperating.loglik;
end

%% SAVE RESULTS
save(fullfile(scriptFolder, 'DCBMA_lamda.mat'))

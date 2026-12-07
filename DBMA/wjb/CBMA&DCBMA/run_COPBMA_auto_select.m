%% %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%% %%
%%                                                                       %%
%%  CCCCC   OOOOO  PPPPPP   BBBBBB   MM   MM    AAA                     %%
%% CC   CC OO   OO PP   PP  BB   BB  MMM MMM   AA AA                    %%
%% CC      OO   OO PPPPPP   BBBBBB   MM M MM  AA   AA                   %%
%% CC   CC OO   OO PP       BB   BB  MM   MM  AAAAAAA                   %%
%%  CCCCC   OOOOO  PP       BBBBBB   MM   MM  AA   AA                   %%
%%                                                                       %%
%% %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%% %%
%% Try candidate copulas and select the family with the largest summed   %%
%% BMA log-likelihood over the calibration period.                       %%
%%                                                                       %%
%% SYNOPSIS: run_COPBMA_auto_select                                      %%
%%                                                                       %%
%% OUTPUTS: COPBMA_auto_select_results.mat                               %%
%%                                                                       %%
%% %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%% %%

clc
clear

scriptFolder = fileparts(mfilename('fullpath'));
addpath(scriptFolder);

%% DEFINE MODEL AVERAGING METHOD
method = 'copbma';                  % Copula-embedded Bayesian model averaging

%% FIXED SETTINGS
options.alpha = 0.05:0.05:0.10;    % significance levels: 1-alpha intervals
options.print = 'yes';             % print output to screen
options.grid_size = 1000;          % grid points for numerical integration
options.maxiter = 1000;            % maximum EM iterations
options.tol = 1e-8;                % EM convergence tolerance

%% NOW LOAD DATA
S = load(fullfile(scriptFolder, 'dataQwjb.txt'));  % forecasts and observations

idx_cal = 1:5479;                                  % calibration period
idx_eval = 5480:7670;                              % evaluation period

%% DEFINE ENSEMBLE AND VECTOR OF VERIFYING OBSERVATIONS
D = S(idx_cal, 1:9);
y_cal = S(idx_cal, 10);
D_eval = S(idx_eval, 1:9);
y_eval = S(idx_eval, 10);

%% COPBMA MARGINAL DISTRIBUTION TO BE USED
options.marginal = 'gen_normal';       % generalized-normal marginal distribution

%% COPBMA -> COPULA FUNCTION NEEDS TO BE DEFINED
options.copula = 'auto';               % select copula by BMA log-likelihood
options.copula_select = 'loglik';      % selection criterion
COPULA = {'gaussian', 't', 'gumbel', 'clayton', 'frank'};

options.idx_cal = idx_cal;
options.idx_eval = idx_eval;
for i = 1:numel(COPULA)
    options_i = options;
    options_i.copula = COPULA{i};

    [cal_i,model_i] = COPBMA(S,options_i);

    final_loglik(i,1) = model_i.loglik;
    copula_name{i,1} = COPULA{i};
end

T = table(copula_name, final_loglik, ...
    'VariableNames', {'Copula','Final_BMA_loglikelihood'});
disp(T)
options.copula_candidates = COPULA;

%% SAVE RESULTS
save(fullfile(scriptFolder, 'COPBMA_auto_select_results.mat'))

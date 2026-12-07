function options = COPBMA_check(S,options)
%% %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%% %%
%%                                                                       %%
%%  CCCCC   OOOOO  PPPPPP   BBBBBB   MM   MM    AAA                     %%
%% CC   CC OO   OO PP   PP  BB   BB  MMM MMM   AA AA                    %%
%% CC      OO   OO PPPPPP   BBBBBB   MM M MM  AA   AA                   %%
%% CC   CC OO   OO PP       BB   BB  MM   MM  AAAAAAA                   %%
%%  CCCCC   OOOOO  PP       BBBBBB   MM   MM  AA   AA                   %%
%%                                                                       %%
%% %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%% %%
%% Checks user setup and assigns default Cop-BMA settings                %%
%%                                                                       %%
%% SYNOPSIS: options = COPBMA_check(S,options)                           %%
%% %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%% %%

if isempty(S) || ~isnumeric(S)
    error('COPBMA:WrongData', 'S should be a numeric matrix');
end

if size(S,2) < 10
    error('COPBMA:WrongData', 'S should have at least 10 columns');
end

if any(~isfinite(S(:)))
    error('COPBMA:WrongData', 'S contains NaN or Inf values');
end

n = size(S,1);

if ~isfield(options, 'idx_cal')
    options.idx_cal = 1:floor(0.70*n);
end

if ~isfield(options, 'idx_eval')
    options.idx_eval = (max(options.idx_cal)+1):n;
end

if ~isfield(options, 'alpha')
    options.alpha = [0.01 0.05 0.10];
end

if ~isfield(options, 'grid_size')
    options.grid_size = 1000;
end

if ~isfield(options, 'maxiter')
    options.maxiter = 1000;
end

if ~isfield(options, 'tol')
    options.tol = 1e-8;
end

if ~isfield(options, 'print')
    options.print = 'yes';
end

if ~isfield(options, 'marginal')
    options.marginal = 'empirical';
end

if ~isfield(options, 'copula')
    options.copula = 'auto';
end

if ~isfield(options, 'copula_candidates')
    options.copula_candidates = {'gaussian', 't', 'gumbel', 'clayton', 'frank'};
end

if ~isfield(options, 'copula_select')
    options.copula_select = 'loglik';
end

if ~isfield(options, 'copula_gof_nboot')
    options.copula_gof_nboot = 30;
end

if ~isfield(options, 'nonnegative')
    options.nonnegative = 'yes';
end

options.idx_cal = options.idx_cal(:);
options.idx_eval = options.idx_eval(:);

if any(options.idx_cal < 1) || any(options.idx_cal > n) || ...
        any(options.idx_eval < 1) || any(options.idx_eval > n)
    error('COPBMA:WrongIndex', 'Calibration/evaluation indices exceed S rows');
end

if isempty(options.idx_cal) || isempty(options.idx_eval)
    error('COPBMA:WrongIndex', ...
        'Calibration and evaluation indices cannot be empty');
end

if any(options.alpha <= 0) || any(options.alpha >= 1)
    error('COPBMA:WrongAlpha', ...
        'options.alpha values must be between zero and one');
end

if ~any(strcmp(options.print, {'yes', 'no'}))
    error('COPBMA:WrongPrint', ...
        'options.print should be ''yes'' or ''no''');
end

if ~any(strcmp(options.marginal, {'empirical', 'gen_normal'}))
    error('COPBMA:WrongMarginal', ...
        'options.marginal should be ''empirical'' or ''gen_normal''');
end

valid_copulas = {'auto', 'gaussian', 't', 'gumbel', 'clayton', 'frank'};

if ~any(strcmp(options.copula, valid_copulas))
    error('COPBMA:WrongCopula', ...
        'options.copula should be auto, gaussian, t, gumbel, clayton, or frank');
end

if ischar(options.copula_candidates)
    options.copula_candidates = {options.copula_candidates};
end

if any(~ismember(options.copula_candidates,valid_copulas(2:end)))
    error('COPBMA:WrongCopulaCandidates', 'Unknown copula candidate');
end

if ~any(strcmp(options.copula_select, {'loglik'}))
    error('COPBMA:WrongCopulaSelect', ...
        'options.copula_select should be ''loglik''');
end

if ~any(strcmp(options.nonnegative, {'yes', 'no'}))
    error('COPBMA:WrongNonnegative', ...
        'options.nonnegative should be ''yes'' or ''no''');
end

end

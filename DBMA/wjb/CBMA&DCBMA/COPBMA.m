function [cal,model] = COPBMA(S,options)
%% %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%% %%
%%                                                                       %%
%%  CCCCC   OOOOO  PPPPPP   BBBBBB   MM   MM    AAA                     %%
%% CC   CC OO   OO PP   PP  BB   BB  MMM MMM   AA AA                    %%
%% CC      OO   OO PPPPPP   BBBBBB   MM M MM  AA   AA                   %%
%% CC   CC OO   OO PP       BB   BB  MM   MM  AAAAAAA                   %%
%%  CCCCC   OOOOO  PP       BBBBBB   MM   MM  AA   AA                   %%
%%                                                                       %%
%% %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%% %%
%% Copula-embedded Bayesian model averaging for matrix S                 %%
%%                                                                       %%
%% SYNOPSIS: [cal,val,model] = COPBMA(S,options)                         %%
%%  where                                                                %%
%%   S         [input] n x 10 matrix; columns 1:9 forecasts, 10 observed %%
%%   options   [input] structure with algorithmic variables              %%
%%         .idx_cal     calibration indices                              %%
%%         .idx_eval    evaluation indices                               %%
%%         .alpha       significance levels of prediction intervals       %%
%%         .grid_size   number of grid points for numerical integration   %%
%%         .maxiter     maximum number of EM iterations                   %%
%%         .tol         EM stopping tolerance                             %%
%%         .print       'yes' or 'no'                                     %%
%%         .marginal    'gen_normal' or 'empirical'                       %%
%%         .copula      't','auto','gaussian','gumbel','clayton','frank'  %%
%%   cal       [output] calibration performance structure                 %%
%%   val       [output] evaluation performance structure                  %%
%%   model     [output] fitted Cop-BMA model                              %%
%%                                                                       %%
%% %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%% %%

if nargin < 2
    options = struct;
end

options = COPBMA_check(S, options);

D_cal = S(options.idx_cal, 1:9);
y_cal = S(options.idx_cal, 10);
D_eval = S(options.idx_eval, 1:9);
y_eval = S(options.idx_eval, 10);

model = COPBMA_train(D_cal, y_cal, options);
cal = COPBMA_eval(model, D_cal, y_cal, options);
% val = COPBMA_eval(model, D_eval, y_eval, options);

% if strcmp(options.print, 'yes')
%     fprintf('\n----- COPBMA weights -----\n');
%     disp(model.weights)
%     fprintf('----- COPBMA selected copulas -----\n');
%     disp(cellfun(@(x) x.family, model.copula, 'UniformOutput', false))
%     fprintf('Calibration RMSE: %8.4f   KGE: %8.4f   mCRPS: %8.4f\n', ...
%         cal.RMSE, cal.KGE, cal.mCRPS);
%     fprintf('Evaluation  RMSE: %8.4f   KGE: %8.4f   mCRPS: %8.4f\n', ...
%         val.RMSE, val.KGE, val.mCRPS);
% end

end

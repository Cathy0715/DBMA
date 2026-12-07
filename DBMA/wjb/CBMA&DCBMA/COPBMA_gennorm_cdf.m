function F = COPBMA_gennorm_cdf(x,par)
%% %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%% %%
%% Generalized normal cumulative distribution function                   %%
%% Formula follows MODELAVG-MATLAB/miscellaneous/gnormcdf.m             %%
%%                                                                       %%
%% SYNOPSIS: F = COPBMA_gennorm_cdf(x,par)                               %%
%% %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%% %%

x = x(:);
mu = par.mu;
alfa = max(par.alpha,realmin);
beta = max(par.tau,realmin);

z = (abs(x-mu)./alfa).^beta;
F = 1/2 + sign(x-mu) .* 1/(2*gamma(1/beta)) .* ...
    gammainc(z,1/beta) * gamma(1/beta);

F = min(max(F, 1e-10), 1-1e-10);

end

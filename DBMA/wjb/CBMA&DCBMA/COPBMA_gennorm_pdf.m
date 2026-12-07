function f = COPBMA_gennorm_pdf(x,par)
%% %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%% %%
%% Generalized normal probability density function                       %%
%% Formula follows MODELAVG-MATLAB/miscellaneous/gnormpdf.m             %%
%%                                                                       %%
%% SYNOPSIS: f = COPBMA_gennorm_pdf(x,par)                               %%
%% %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%% %%

x = x(:);
mu = par.mu;
alfa = max(par.alpha,realmin);
beta = max(par.tau,realmin);

f = beta ./ (2*alfa .* gamma(1./beta)) .* ...
    exp(-(abs(x-mu)./alfa).^beta);

f = max(f,realmin);

end

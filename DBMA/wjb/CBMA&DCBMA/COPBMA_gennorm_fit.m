function par = COPBMA_gennorm_fit(x)
%% %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%% %%
%% Maximum-likelihood fit of generalized normal marginal distribution    %%
%% Uses the same PDF parameterization as MODELAVG gnormpdf/gnormcdf      %%
%%                                                                       %%
%% SYNOPSIS: par = COPBMA_gennorm_fit(x)                                 %%
%% %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%% %%

x = x(:);
mu0 = median(x);
s0 = std(x);

if ~isfinite(s0) || s0 <= 0
    s0 = max(iqr(x)/1.349,eps);
end

if ~isfinite(s0) || s0 <= 0
    s0 = max(abs(mu0),1) * 1e-3;
end

tau0 = 2;
alpha0 = s0 / sqrt(gamma(3/tau0)/gamma(1/tau0));
p0 = [mu0, log(alpha0), log(tau0)];

opts = optimset('Display', 'off', 'MaxIter', 2000, 'MaxFunEvals', 5000);
p = fminsearch(@(q) negloglik(q,x), p0, opts);

par.mu = p(1);
par.alpha = exp(p(2));
par.tau = min(max(exp(p(3)),0.2),50);
par.beta = par.tau;
par.loglik = -negloglik([par.mu, log(par.alpha), log(par.tau)], x);

end

function nll = negloglik(p,x)
par.mu = p(1);
par.alpha = exp(p(2));
par.tau = min(max(exp(p(3)),0.2),50);
f = COPBMA_gennorm_pdf(x, par);
nll = -sum(log(max(f,realmin)));

if ~isfinite(nll)
    nll = realmax;
end
end

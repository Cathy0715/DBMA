function cop = COPBMA_fit_copula(u,v,family)
%% %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%% %%
%% Fits one bivariate copula candidate by maximum likelihood             %%
%%                                                                       %%
%% SYNOPSIS: cop = COPBMA_fit_copula(u,v,family)                         %%
%% %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%% %%

u = min(max(u(:), 1e-10), 1-1e-10);
v = min(max(v(:), 1e-10), 1-1e-10);

opts = optimset('Display', 'off', 'MaxIter', 1000, 'MaxFunEvals', 3000);

switch family
    case 'gaussian'
        x = COPBMA_norminv01(u);
        y = COPBMA_norminv01(v);
        rho = corr(x, y, 'type', 'Pearson', 'rows', 'complete');
        cop.family = family;
        cop.rho = min(max(rho, -0.98), 0.98);

    case 't'
        tau = corr(u, v, 'type', 'Kendall', 'rows', 'complete');
        rho0 = sin(pi/2*tau);
        if ~isfinite(rho0)
            rho0 = 0;
        end
        rho = min(max(rho0, -0.98), 0.98);
        nu_grid = [3 4 5 6 8 10 15 20 30 50 80];
        nll = inf(size(nu_grid));

        for i = 1:numel(nu_grid)
            cop_i.family = family;
            cop_i.rho = rho;
            cop_i.nu = nu_grid(i);
            nll(i) = -sum(log(COPBMA_copula_pdf(u, v, cop_i) + realmin));
        end

        [~, id] = min(nll);
        cop.family = family;
        cop.rho = rho;
        cop.nu = nu_grid(id);

    case 'clayton'
        tau = corr(u, v, 'type', 'Kendall', 'rows', 'complete');
        if ~isfinite(tau) || tau <= 0
            tau = 0.05;
        end
        theta = fminbnd(@(th) negloglik_theta_value(th, u, v, family), ...
            1e-6, 50, opts);
        cop.family = family;
        cop.theta = theta;

    case 'gumbel'
        tau = corr(u, v, 'type', 'Kendall', 'rows', 'complete');
        if ~isfinite(tau) || tau <= 0
            tau = 0.05;
        end
        theta = fminbnd(@(th) negloglik_theta_value(th, u, v, family), ...
            1+1e-6, 50, opts);
        cop.family = family;
        cop.theta = theta;

    case 'frank'
        [nll_pos, theta_pos] = fit_frank_sign(u, v, 1, opts);
        [nll_neg, theta_neg] = fit_frank_sign(u, v, -1, opts);
        cop.family = family;

        if nll_pos <= nll_neg
            cop.theta = theta_pos;
        else
            cop.theta = theta_neg;
        end

    otherwise
        error('COPBMA:WrongCopula', 'Unknown copula family');
end

c = COPBMA_copula_pdf(u, v, cop);
cop.loglik = sum(log(c + realmin));

end

function nll = negloglik_theta_value(theta,u,v,family)
cop.family = family;
cop.theta = theta;
c = COPBMA_copula_pdf(u, v, cop);
nll = -sum(log(c + realmin));
if ~isfinite(nll)
    nll = realmax;
end
end

function [nll,theta] = fit_frank_sign(u,v,sgn,opts)
theta_abs = fminbnd(@(th) negloglik_frank_value(th, u, v, sgn), ...
    1e-6, 50, opts);
theta = sgn * theta_abs;
cop.family = 'frank';
cop.theta = theta;
nll = -sum(log(COPBMA_copula_pdf(u, v, cop) + realmin));
end

function nll = negloglik_frank_value(theta_abs,u,v,sgn)
cop.family = 'frank';
cop.theta = sgn * theta_abs;
c = COPBMA_copula_pdf(u, v, cop);
nll = -sum(log(c + realmin));
if ~isfinite(nll)
    nll = realmax;
end
end

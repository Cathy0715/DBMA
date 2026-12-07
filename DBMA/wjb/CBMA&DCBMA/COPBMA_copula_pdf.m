function c = COPBMA_copula_pdf(u,v,cop)
%% %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%% %%
%% Bivariate copula density for Cop-BMA candidates                       %%
%%                                                                       %%
%% SYNOPSIS: c = COPBMA_copula_pdf(u,v,cop)                              %%
%% %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%% %%

u = min(max(u, 1e-10), 1-1e-10);
v = min(max(v, 1e-10), 1-1e-10);

switch cop.family
    case 'gaussian'
        c = COPBMA_gaussian_copula_pdf(u, v, cop.rho);

    case 't'
        rho = min(max(cop.rho, -0.98), 0.98);
        nu = max(cop.nu,2.01);
        x = tinv(u,nu);
        y = tinv(v,nu);
        q = (x.^2 - 2*rho*x.*y + y.^2) ./ (1-rho^2);
        log_biv = gammaln((nu+2)/2) - gammaln(nu/2) - ...
            log(nu*pi) - 0.5*log(1-rho^2) - (nu+2)/2 .* log1p(q/nu);
        log_uni_x = t_logpdf_local(x, nu);
        log_uni_y = t_logpdf_local(y, nu);
        c = exp(log_biv - log_uni_x - log_uni_y);

    case 'clayton'
        theta = max(cop.theta,1e-6);
        a = u.^(-theta) + v.^(-theta) - 1;
        c = (theta+1) .* (u.*v).^(-theta-1) .* a.^(-2-1/theta);

    case 'gumbel'
        theta = max(cop.theta,1+1e-6);
        lu = -log(u); lv = -log(v);
        A = lu.^theta + lv.^theta;
        C = exp(-A.^(1/theta));
        c = C .* (lu.*lv).^(theta-1) ./ (u.*v) .* ...
            A.^(2/theta-2) .* (A.^(1/theta) + theta - 1);

    case 'frank'
        theta = cop.theta;

        if abs(theta) < 1e-6
            c = ones(size(u));
        else
            e = exp(-theta);
            eu = exp(-theta*u); ev = exp(-theta*v);
            den = (e - 1 + (eu - 1).*(ev - 1)).^2;
            c = -theta * (e - 1) .* exp(-theta*(u+v)) ./ den;
        end

    otherwise
        error('COPBMA:WrongCopula', 'Unknown copula family');
end

c(~isfinite(c)) = realmin;
c = max(c,realmin);

end

function y = t_logpdf_local(x,nu)
y = gammaln((nu+1)/2) - gammaln(nu/2) - 0.5*log(nu*pi) - ...
    (nu+1)/2 .* log1p(x.^2/nu);
end

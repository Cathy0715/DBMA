function c = COPBMA_gaussian_copula_pdf(u,v,rho)
%% %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%% %%
%% Bivariate Gaussian copula density                                     %%
%%                                                                       %%
%% SYNOPSIS: c = COPBMA_gaussian_copula_pdf(u,v,rho)                     %%
%% %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%% %%

u = min(max(u, 1e-10), 1-1e-10);
v = min(max(v, 1e-10), 1-1e-10);
x = COPBMA_norminv01(u);
z = COPBMA_norminv01(v);
rho = min(max(rho, -0.98), 0.98);

c = 1 ./ sqrt(1-rho^2) .* exp((2*rho*x.*z - rho^2*(x.^2+z.^2)) ...
    ./ (2*(1-rho^2)));

c = max(c,realmin);

end

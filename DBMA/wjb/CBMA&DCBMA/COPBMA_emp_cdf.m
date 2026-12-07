function u = COPBMA_emp_cdf(xsort,x)
%% %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%% %%
%% Empirical CDF with Weibull plotting positions                         %%
%%                                                                       %%
%% SYNOPSIS: u = COPBMA_emp_cdf(xsort,x)                                 %%
%% %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%% %%

xsort = sort(xsort(:));
x = x(:);
n = numel(xsort);
u = nan(size(x));

for i = 1:numel(x)
    r = sum(xsort <= x(i));
    u(i) = r/(n+1);
end

u = min(max(u,1/(n+1)), n/(n+1));

end

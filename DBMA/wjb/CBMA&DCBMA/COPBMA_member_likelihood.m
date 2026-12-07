function L = COPBMA_member_likelihood(model,D,y)
%% %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%% %%
%% Conditional density p(y|f_k) for all observations and members         %%
%%                                                                       %%
%% SYNOPSIS: L = COPBMA_member_likelihood(model,D,y)                     %%
%% %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%% %%

[n,K] = size(D);
L = nan(n,K);

switch model.marginal
    case 'empirical'
        uy = COPBMA_emp_cdf(model.y_sort, y(:));
        fy = COPBMA_kde_pdf(model.y_cal, y(:));
        fy = max(fy,realmin);

        for k = 1:K
            uf = COPBMA_emp_cdf(model.f_sort(:,k), D(:,k));
            c = COPBMA_copula_pdf(uy, uf, model.copula{k});
            L(:,k) = max(c .* fy,realmin);
        end

    case 'gen_normal'
        uy = COPBMA_gennorm_cdf(y(:), model.y_gennorm);
        fy = COPBMA_gennorm_pdf(y(:), model.y_gennorm);
        fy = max(fy,realmin);

        for k = 1:K
            uf = COPBMA_gennorm_cdf(D(:,k), model.f_gennorm(k));
            c = COPBMA_copula_pdf(uy, uf, model.copula{k});
            L(:,k) = max(c .* fy,realmin);
        end
end

end

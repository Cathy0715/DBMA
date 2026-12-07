function model = COPBMA_train(D,y,options)
%% %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%% %%
%% Trains Cop-BMA weights with an EM algorithm                           %%
%%                                                                       %%
%% SYNOPSIS: model = COPBMA_train(D,y,options)                           %%
%%  where                                                                %%
%%   D       [input] n x K matrix with ensemble forecasts                 %%
%%   y       [input] n x 1 vector with verifying observations             %%
%%   options [input] structure returned by COPBMA_check                  %%
%%   model   [output] fitted Cop-BMA model                                %%
%% %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%% %%

[n,K] = size(D);
Y = y(:);

model.D_cal = D;
model.y_cal = Y;
model.K = K;
model.options = options;
model.marginal = options.marginal;

low = min([Y; D(:)]);
high = max([Y; D(:)]);
pad = 0.10 * max(high-low,eps);

if isfield(options, 'nonnegative') && strcmp(options.nonnegative, 'yes')
    grid_low = 0;
else
    grid_low = low - pad;
end

grid_high = max(high+pad, grid_low+eps);
model.y_grid = linspace(grid_low,grid_high,options.grid_size)';

switch model.marginal
    case 'empirical'
        model.y_sort = sort(Y);
        for k = 1:K
            model.f_sort(:,k) = sort(D(:,k));
        end
        model.fy_grid = COPBMA_kde_pdf(Y, model.y_grid);
        model.fy_grid = max(model.fy_grid,realmin);
        model.Fy_grid = COPBMA_emp_cdf(model.y_sort, model.y_grid);
        Uy = COPBMA_emp_cdf(model.y_sort, Y);
        Uf_all = nan(n,K);
        for k = 1:K
            Uf_all(:,k) = COPBMA_emp_cdf(model.f_sort(:,k), D(:,k));
        end
        model.copula = COPBMA_select_global_copula(Uy, Uf_all, options);

    case 'gen_normal'
        model.y_gennorm = COPBMA_gennorm_fit(Y);
        for k = 1:K
            model.f_gennorm(k) = COPBMA_gennorm_fit(D(:,k)); %#ok<AGROW>
        end
        model.fy_grid = COPBMA_gennorm_pdf(model.y_grid, model.y_gennorm);
        model.fy_grid = max(model.fy_grid,realmin);
        model.Fy_grid = COPBMA_gennorm_cdf(model.y_grid, model.y_gennorm);
        Uy = COPBMA_gennorm_cdf(Y, model.y_gennorm);
        Uf_all = nan(n,K);
        for k = 1:K
            Uf_all(:,k) = COPBMA_gennorm_cdf(D(:,k), model.f_gennorm(k));
        end
        model.copula = COPBMA_select_global_copula(Uy, Uf_all, options);
end

L = COPBMA_member_likelihood(model, D, Y);
w = ones(1,K) / K;
loglik_old = -inf;

for iter = 1:options.maxiter
    den = L*w' + realmin;
    z = bsxfun(@rdivide, bsxfun(@times, L, w), den);
    w = mean(z,1);
    w = max(w,realmin);
    w = w / sum(w);
    loglik = sum(log(L*w' + realmin));
    if abs(loglik-loglik_old) < options.tol * (1 + abs(loglik_old))
        break
    end
    loglik_old = loglik;
end

model.weights = w;
model.loglik = loglik;
model.EM_iter = iter;
model.member_loglik = sum(log(L + realmin),1);

end

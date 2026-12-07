function pdf_mix = COPBMA_pdf_grid(model,drow)
%% %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%% %%
%% Computes Cop-BMA predictive density on the model grid for one time    %%
%%                                                                       %%
%% SYNOPSIS: pdf_mix = COPBMA_pdf_grid(model,drow)                       %%
%% %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%% %%

K = model.K;
grid = model.y_grid;
uy = model.Fy_grid;
pdf_mix = zeros(size(grid));

for k = 1:K
    switch model.marginal
        case 'empirical'
            uf = COPBMA_emp_cdf(model.f_sort(:,k), drow(k));
        case 'gen_normal'
            uf = COPBMA_gennorm_cdf(drow(k), model.f_gennorm(k));
    end

    c = COPBMA_copula_pdf(uy, uf*ones(size(uy)), model.copula{k});
    pdf_mix = pdf_mix + model.weights(k) * c .* model.fy_grid;
end

area = trapz(grid,pdf_mix);

if area <= 0 || ~isfinite(area)
    pdf_mix = ones(size(grid))/(grid(end)-grid(1));
else
    pdf_mix = pdf_mix ./ area;
end

end

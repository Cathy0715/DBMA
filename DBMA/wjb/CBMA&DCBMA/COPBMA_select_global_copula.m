function copulas = COPBMA_select_global_copula(Uy,Uf_all,options)
%% %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%% %%
%% Selects one global copula family and fits member-specific parameters  %%
%%                                                                       %%
%% SYNOPSIS: copulas = COPBMA_select_global_copula(Uy,Uf_all,options)    %%
%% %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%% %%

if strcmp(options.copula, 'auto')
    candidates = options.copula_candidates;
else
    candidates = {options.copula};
end

[~,K] = size(Uf_all);
best_score = -inf;
best_copulas = cell(1,K);
best_gof = [];
all_gof = cell(numel(candidates),1);

for i = 1:numel(candidates)
    family = candidates{i};
    trial = cell(1,K);
    gof_i = [];

    switch options.copula_select
        case 'loglik'
            score = 0;
            loglik = nan(1,K);

            for k = 1:K
                trial{k} = COPBMA_fit_copula(Uy, Uf_all(:,k), family);
                loglik(k) = trial{k}.loglik;
                score = score + loglik(k);
            end

            gof_i.family = family;
            gof_i.member_loglik = loglik;
            gof_i.score = score;
    end

    all_gof{i} = gof_i;

    if score > best_score
        best_score = score;
        best_copulas = trial;
        best_gof = gof_i;
    end
end

copulas = best_copulas;

for k = 1:K
    copulas{k}.global_score = best_score;
    if ~isempty(best_gof)
        copulas{k}.global_gof = best_gof;
        copulas{k}.global_gof_all = all_gof;
    end
end

end

function [weights,member_likelihood] = DCBMA_dynamic_weights(model,D,y,options)
%% %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%% %%
%% Dynamic DCBMA weights from previous-step member likelihoods           %%
%%                                                                       %%
%% SYNOPSIS: [weights,member_likelihood] = DCBMA_dynamic_weights(model,D,%%
%%               y,options)                                              %%
%%                                                                       %%
%% %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%% %%

[n,K] = size(D);
base_weights = model.weights(:)';
weights = repmat(base_weights, n, 1);

member_likelihood = COPBMA_member_likelihood(model, D, y(:));
threshold = options.dynamic_threshold;
lamda = options.lamda;

for t = 2:n
    prev_pdf = member_likelihood(t-1,:);
    high_pdf = max(prev_pdf);
    low_pdf = min(prev_pdf);
    cutoff = low_pdf + threshold * (high_pdf - low_pdf);

    weak = prev_pdf < cutoff;
    winner = find(prev_pdf == high_pdf, 1, 'first');

    weights(t,:) = base_weights;
    shifted_weight = sum(weights(t,weak))*(1-lamda);
    weights(t,weak) = weights(t,weak)*lamda;
    weights(t,winner) = weights(t,winner) + shifted_weight;

    total_weight = sum(weights(t,:));
    if total_weight <= 0 || ~isfinite(total_weight)
        weights(t,:) = base_weights;
    else
        weights(t,:) = weights(t,:) / total_weight;
    end
end

end

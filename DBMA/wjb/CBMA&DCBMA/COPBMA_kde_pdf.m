function f = COPBMA_kde_pdf(sample,x)
%% %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%% %%
%% Gaussian-kernel marginal density estimate                             %%
%%                                                                       %%
%% SYNOPSIS: f = COPBMA_kde_pdf(sample,x)                                %%
%% %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%% %%

sample = sample(:);
x = x(:);
n = numel(sample);
h = 1.06 * std(sample) * n^(-1/5);

if ~isfinite(h) || h <= 0
    h = max(iqr(sample)/1.349,eps) * n^(-1/5);
end

if ~isfinite(h) || h <= 0
    h = max(abs(mean(sample)),1) * 1e-3;
end

f = zeros(size(x));
block = 2000;

for i = 1:block:numel(x)
    id = i:min(i+block-1,numel(x));
    z = bsxfun(@rdivide, bsxfun(@minus, x(id), sample'), h);
    f(id) = mean(exp(-0.5*z.^2),2) ./ (sqrt(2*pi)*h);
end

f = max(f,realmin);

end

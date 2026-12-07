function output = DCBMA_eval(model,D,y,options)
%% %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%% %%
%% Evaluates dynamic DCBMA forecast distribution and point forecast        %%
%%                                                                       %%
%% SYNOPSIS: output = DCBMA_eval(model,D,y,options)                      %%
%%  where                                                                %%
%%   model   [input] fitted COPBMA base model                            %%
%%   D       [input] n x K matrix with ensemble forecasts                 %%
%%   y       [input] n x 1 vector with verifying observations             %%
%%   options [input] structure with alpha and dynamic settings            %%
%%   output  [output] structure with MODELAVG-style scores                %%
%%                                                                       %%
%% %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%% %%

[n,K] = size(D); %#ok<ASGLU>
y = y(:);
grid = model.y_grid;

na = numel(options.alpha);
g = 1 - options.alpha;
gam = sort([(1-g)/2, (1-g)/2 + g]);

[dyn_weights,member_likelihood] = DCBMA_dynamic_weights(model, D, y, options);

[pdf_Y,cdf_Y,Ye,var_mix] = deal(nan(n,1));
pred = nan(n,numel(gam));
mix_norm = nan(n,2);

CRPS = nan(n,1);
QS = nan(n,1);
LS = nan(n,1);
SS = nan(n,1);
ES = nan(n,1);

for t = 1:n
    pdf_t = DCBMA_pdf_grid(model, D(t,:), dyn_weights(t,:));
    cdf_t = cumtrapz(grid, pdf_t);
    cdf_t = cdf_t ./ max(cdf_t(end), realmin);

    pdf_Y(t) = interp1(grid, pdf_t, y(t), 'linear', realmin);
    cdf_Y(t) = interp1(grid, cdf_t, y(t), 'linear', 'extrap');
    cdf_Y(t) = min(max(cdf_Y(t), 0), 1);

    [cdf_u,ia] = unique(cdf_t, 'stable');
    grid_u = grid(ia);
    if numel(cdf_u) < 2
        cdf_u = [0; 1];
        grid_u = [grid(1); grid(end)];
    end

    pred(t,:) = interp1(cdf_u, grid_u, gam, 'linear', 'extrap');
    if isfield(options, 'nonnegative') && strcmp(options.nonnegative, 'yes')
        pred(t,:) = max(pred(t,:), 0);
    end
    Ye(t) = trapz(grid, grid.*pdf_t);
    
    if isfield(options, 'nonnegative') && strcmp(options.nonnegative, 'yes')
        Ye(t) = max(Ye(t), 0);
    end    
    var_mix(t) = trapz(grid, (grid-Ye(t)).^2.*pdf_t);
    mix_norm(t,1) = trapz(grid, abs(pdf_t));
    mix_norm(t,2) = sqrt(trapz(grid, pdf_t.^2));
    CRPS(t) = -trapz(grid, (cdf_t - double(y(t) <= grid)).^2);
    QS(t) = 2*pdf_Y(t) - mix_norm(t,2)^2;
    LS(t) = log2(max(pdf_Y(t), realmin));
    SS(t) = pdf_Y(t) / max(mix_norm(t,2), realmin);

    q = linspace(0.001, 0.999, 200);
    draws = interp1(cdf_u, grid_u, q, 'linear', 'extrap');
    if isfield(options, 'nonnegative') && strcmp(options.nonnegative, 'yes')
        draws = max(draws, 0);
    end
    ES(t) = energy_score_local(draws, y(t), 2);
end

output.pred = pred;
output.pdf_Y = pdf_Y;
output.cdf_Y = cdf_Y;
output.Ye = Ye;
output.var_mix = var_mix;
output.mix_norm = mix_norm;
output.CRPS = CRPS;
output.QS = QS;
output.LS = LS;
output.SS = SS;
output.ES = ES;
output.opt = dyn_weights;
output.ML = dyn_weights;
output.base_weights = model.weights;
output.member_likelihood = member_likelihood;

for i = 1:na
    output.coverage(1,i) = 100 * sum((pred(:,i) < y) & ...
        (y < pred(:,2*na-(i-1)))) / n;
    output.spread(1,i) = mean(pred(:,2*na-(i-1)) - pred(:,i));
end

e = y - Ye;
output.RMSE = sqrt(mean(e.^2));
output.R2 = 1 - sum(e.^2)/sum((y-mean(y)).^2);
output.R = corr(Ye, y, 'type', 'Pearson', 'rows', 'complete');
output.KGE = COPBMA_kge(y, Ye);
output.mRLBL_anal = COPBMA_rlbl(cdf_Y);
output.mCv_anal = mean(sqrt(max(var_mix,0))./max(abs(Ye),realmin));
output.mQS = mean(QS);
output.mLS = mean(LS);
output.mSS = mean(SS);
output.mCRPS = mean(CRPS);
output.mES = mean(ES);
output.loglik = sum(log(max(pdf_Y,realmin)));

output.summary = table(output.RMSE, output.R2, output.R, output.KGE, ...
    output.loglik, output.mQS, output.mLS, output.mSS, output.mCRPS, ...
    output.mES, output.mRLBL_anal, ...
    'VariableNames', {'RMSE', 'R2', 'R', 'KGE', 'loglik', 'mQS', ...
    'mLS', 'mSS', 'mCRPS', 'mES', 'Reliability'});

end

function ES = energy_score_local(fcst,obs,beta)
fcst = sort(fcst(:)');
m = numel(fcst);
first_term = 0;

for i = 1:m
    first_term = first_term + sum(abs(fcst - fcst(i)).^beta);
end

second_term = sum(abs(fcst - obs).^beta);
ES = 1/2 * first_term/m^2 - second_term/m;
end

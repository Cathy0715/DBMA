function T = compute_kge_components_a4(seeds)
% COMPUTE_KGE_COMPONENTS_A4 Compute KGE components from saved BMA/DBMA results.
%
%   T = compute_kge_components_a4();
%   T = compute_kge_components_a4(354317);
%   T = compute_kge_components_a4([354317 129622]);
%
% This program reads only:
%   <seedN>/bma_results_s*.mat
%   <seedN>/dbma_results_s*.mat
%   <A4>/dataQwjb.txt  (observed discharge and years; A4-local copy)
%
% It does NOT rerun chains, cal, BMA/DBMA, or lambda search.
%
% Component convention used here:
%   alpha_std  = std(simulation) / std(observation)
%   beta_mean  = mean(simulation) / mean(observation)
%   r          = (mean(sim.*obs) - mean(sim)*mean(obs)) / ...
%                (std(sim)*std(obs))          % same as compKGE.m
%   KGE        = 1 - sqrt((r-1)^2 + (alpha_std-1)^2 + (beta_mean-1)^2)
%
% The primary r/KGE columns reproduce the KGE values already saved in
% results_summary_s*.csv.  For audit, r_pearson and KGE_pearson use the
% standard Pearson correlation coefficient with Bessel-corrected covariance.
%
% NOTE: the older project file compKGE.m uses different symbol names:
%   compKGE.alfa = beta_mean here, compKGE.beta = alpha_std here.

HERE     = fileparts(mfilename('fullpath'));
A4DIR    = HERE;
DATAFILE = fullfile(A4DIR,'dataQwjb.txt');
OUTFILE  = fullfile(A4DIR,'kge_components_a4.csv');

if nargin < 1 || isempty(seeds)
    seeds = [354317 129622 151438 631669];
end

seedmap = containers.Map( ...
    {'354317','129622','151438','631669'}, ...
    {'seed1','seed2','seed3','seed4'});

S = load(DATAFILE);
idx_eval = 5480:7670;
YYeva = S(idx_eval,11);
isOp = YYeva < 2008;
isTe = YYeva >= 2008;
y_op = S(idx_eval(isOp),10);
y_te = S(idx_eval(isTe),10);

fieldNames = {'folder','seed','model','period','n', ...
              'alpha_std','beta_mean','r','KGE', ...
              'r_pearson','KGE_pearson', ...
              'compKGE_alfa_mean','compKGE_beta_std'};
R = struct();
for f = 1:numel(fieldNames)
    R.(fieldNames{f}) = [];
end

k = 0;
for si = 1:numel(seeds)
    s = seeds(si);
    key = num2str(s);
    if ~isKey(seedmap,key)
        warning('Unknown seed %d; skipped.',s);
        continue;
    end

    folder = seedmap(key);
    bmaFile  = fullfile(HERE,folder,sprintf('bma_results_s%d.mat',s));
    dbmaFile = fullfile(HERE,folder,sprintf('dbma_results_s%d.mat',s));
    if ~exist(bmaFile,'file') || ~exist(dbmaFile,'file')
        warning('Result files missing for seed %d; skipped.',s);
        continue;
    end

    B = load(bmaFile);
    D = load(dbmaFile);

    yrop = YYeva(isOp); yrte = YYeva(isTe);
    cases = { B.bmaOp,  y_op, 'BMA',  'op',  yrop ; ...
              B.bmaTe,  y_te, 'BMA',  'te',  yrte ; ...
              D.dbmaOp, y_op, 'DBMA', 'op',  yrop ; ...
              D.dbmaTe, y_te, 'DBMA', 'te',  yrte };

    for ci = 1:size(cases,1)
        val    = cases{ci,1};
        obs    = cases{ci,2};
        model  = cases{ci,3};
        period = cases{ci,4};
        yr     = cases{ci,5};
        sim = val.Ye(:);
        obs = obs(:);

        [alpha_std,beta_mean,r,KGE,r_pearson,KGE_pearson] = ...
            kge_components(obs,sim);
        % KGE column: yearly average (same convention as NSE / REP / REV).
        % Component columns (alpha_std/beta_mean/r) stay whole-period.
        KGE = compKGE_annual(obs,sim,yr);

        k = k + 1;
        R(k).folder             = folder;
        R(k).seed               = s;
        R(k).model              = model;
        R(k).period             = period;
        R(k).n                  = numel(obs);
        R(k).alpha_std          = alpha_std;
        R(k).beta_mean          = beta_mean;
        R(k).r                  = r;
        R(k).KGE                = KGE;
        R(k).r_pearson          = r_pearson;
        R(k).KGE_pearson        = KGE_pearson;
        R(k).compKGE_alfa_mean  = beta_mean;
        R(k).compKGE_beta_std   = alpha_std;
    end
end

if k == 0
    T = table();
    warning('No KGE component rows were computed.');
    return;
end

T = struct2table(R(1:k));
writetable(T,OUTFILE);
disp(T);
fprintf('Saved KGE component table: %s\n',OUTFILE);
end

% ------------------------------------------------------------------------- %
function [alpha_std,beta_mean,r,KGE,r_pearson,KGE_pearson] = ...
    kge_components(obs,sim)
% KGE_COMPONENTS KGE components with alpha = std ratio, beta = mean ratio.
ok = isfinite(obs) & isfinite(sim);
obs = obs(ok);
sim = sim(ok);
m = numel(obs);

mo = mean(obs);
ms = mean(sim);
so = std(obs);
ss = std(sim);

alpha_std = ss / so;
beta_mean = ms / mo;

% Primary r: exactly the convention used by the project compKGE.m.
r = (mean(sim .* obs) - ms * mo) / (so * ss);
KGE = 1 - sqrt((r - 1).^2 + (alpha_std - 1).^2 + (beta_mean - 1).^2);

% Audit columns: standard Pearson r with Bessel-corrected covariance.
covPearson = sum((obs - mo) .* (sim - ms)) / (m - 1);
r_pearson = covPearson / (so * ss);
KGE_pearson = 1 - sqrt((r_pearson - 1).^2 + ...
                       (alpha_std - 1).^2 + (beta_mean - 1).^2);
end

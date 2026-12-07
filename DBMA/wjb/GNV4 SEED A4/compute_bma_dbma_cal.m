function compute_bma_dbma_cal(seed)
% COMPUTE_BMA_DBMA_CAL  Compute BMA and DBMA results for the GN V4 seeds,
%                       reading baseline weights from an existing cal file.
%
%   compute_bma_dbma_cal()               all four study seeds
%   compute_bma_dbma_cal(354317)         one seed
%   compute_bma_dbma_cal([354317 129622])
%
% This program does NOT rebuild cal.  It reads <seedN>/cal_gnormal_V4_s*.mat
% and uses outF.ML as the BMA/DBMA baseline.  Run chain_to_cal.m first if the
% cal files must be regenerated from chains (e.g. last-90% MAP).
%
% PORTABLE: paths derived from this file via mfilename; no absolute paths.
%   HERE    = <this file's folder>              (DBMA/wjb/GNV4 SEED A4)
%   A4DIR   = HERE                              (all A4 inputs and outputs)
%   WJB_DIR = parent of HERE                    (DBMA/wjb)
%   DBMA_DIR= parent of WJB_DIR                 (algorithm functions)
%   MODULES = parent of DBMA_DIR                (Modules and Data3)
%   DATAFILE= <A4DIR>/dataQwjb.txt
%
% OUTPUT (per seed, into <seedN>/):
%   bma_results_s*.mat, dbma_results_s*.mat,
%   results_summary_s*.csv, lambda_search_s*.csv

% ---------------- relative paths ----------------
HERE     = fileparts(mfilename('fullpath'));
A4DIR    = HERE;
WJB_DIR  = fileparts(A4DIR);
DBMA_DIR = fileparts(WJB_DIR);
MODULES  = fileparts(DBMA_DIR);
SEEDDIR  = A4DIR;
DATAFILE = fullfile(A4DIR,'dataQwjb.txt');

addpath(genpath(MODULES));
set(groot,'DefaultFigureVisible','off');

fprintf('\n============================================================\n');
fprintf('compute_bma_dbma_cal  %s\n', datestr(now));
fprintf('HERE    = %s\n', HERE);
fprintf('SEEDDIR = %s\n', SEEDDIR);
fprintf('============================================================\n');

% ---------------- seed map ----------------
seedmap = containers.Map( ...
    {'354317','129622','151438','631669'}, ...
    {'seed1','seed2','seed3','seed4'});
allSeeds = [354317 129622 151438 631669];
if nargin < 1 || isempty(seed), seed = allSeeds; end

% ---------------- shared configuration ----------------
method = 'bma';
options.PDF      = 'gen_normal';
options.VAR      = '4';
options.TAU      = '2';
options.alpha    = [0.05:0.05:0.95];
options.print    = 'no';
options.postproc = 'yes';

% ---------------- data ----------------
S = load(DATAFILE);
idx_eval = 5480:7670;
YYeva = S(idx_eval,11);
isOp  = YYeva < 2008;                % operational period
isTe  = YYeva >= 2008;               % testing period
a = zeros(1,9); b = ones(1,9);       % no bias correction (WJB)
D_op = S(idx_eval(isOp),1:9);  y_op = S(idx_eval(isOp),10);
D_te = S(idx_eval(isTe),1:9);  y_te = S(idx_eval(isTe),10);

flds = {'mQS','mLS','mSS','mCRPS','mES','mRLBL_anal','mCv_anal', ...
        'coverage1','spread1','loglik','RMSE','R2','KGE', ...
        'NSE','REP','REV','ET','CRC','DI','HH','alpha1', ...
        'REP_abs','REV_abs','ET_abs'};

for si = 1:numel(seed)
    s = seed(si); key = num2str(s);
    if ~isKey(seedmap,key)
        fprintf('SKIP seed %d (not one of the four study seeds)\n',s); continue;
    end
    outdir  = fullfile(SEEDDIR, seedmap(key));
    calFile = fullfile(outdir, sprintf('cal_gnormal_V4_s%d.mat',s));
    if ~exist(calFile,'file')
        fprintf('SKIP seed %d (cal file missing: %s)\n',s,calFile); continue;
    end

    r = load(calFile);
    % Accept both cal layouts: GNV4SEED0-style top-level 'output', and the
    % older N4-style 'outF'.  Both carry .ML (1x27) as the BMA/DBMA baseline.
    if isfield(r,'output')
        output = r.output;
    elseif isfield(r,'outF')
        output = r.outF;
    else
        fprintf('SKIP seed %d (cal has neither .output nor .outF)\n',s); continue;
    end
    fprintf('\n=== seed %d -> %s ===\n', s, seedmap(key));
    fprintf('baseline ML size=%s, loglik(cal)=%.4f\n', ...
        mat2str(size(output.ML)), output.loglik);

    % ---- BMA on both periods ----
    fprintf('computing BMA operational (n=%d)...\n', numel(y_op));
    bmaOp = eval_bma(method,D_op,y_op,options,a,b,output);
    fprintf('computing BMA testing (n=%d)...\n', numel(y_te));
    bmaTe = eval_bma(method,D_te,y_te,options,a,b,output);

    % ---- DBMA lambda search + both periods ----
    lams = 0.1:0.1:0.9;
    fprintf('DBMA lambda search on operational period...\n');
    search = zeros(numel(lams),4);    % [lambda loglik mQS mCRPS]
    for j = 1:numel(lams)
        vj = MOD_DBMA2(D_op,y_op,options,a,b,output,lams(j));
        search(j,:) = [lams(j) vj.loglik vj.mQS vj.mCRPS];
    end
    [~,best] = max(search(:,2));      % Eq.(13): maximize loglik
    lamStar = search(best,1);
    fprintf('lambda* = %.2f (loglik=%.4f)\n', lamStar, search(best,2));

    fprintf('computing DBMA operational (lambda=%.2f)...\n', lamStar);
    dbmaOp = eval_dbma(D_op,y_op,options,a,b,output,lamStar);
    fprintf('computing DBMA testing (lambda=%.2f)...\n', lamStar);
    dbmaTe = eval_dbma(D_te,y_te,options,a,b,output,lamStar);

    % ---- save raw results ----
    save(fullfile(outdir,sprintf('bma_results_s%d.mat',s)), ...
        'bmaOp','bmaTe','options');
    save(fullfile(outdir,sprintf('dbma_results_s%d.mat',s)), ...
        'dbmaOp','dbmaTe','lamStar','search','options');

    % ---- summary tables (same corrected conventions as fix_summary0/2) ----
    res = {bmaOp, bmaTe, dbmaOp, dbmaTe};
    periodMask = {isOp, isTe, isOp, isTe};
    T = zeros(4,numel(flds));
    for j = 1:4
        T(j,:) = metrics(res{j}, S, idx_eval, periodMask{j});
    end
    tbl = array2table(T,'RowNames',{'BMA_op','BMA_te','DBMA_op','DBMA_te'}, ...
        'VariableNames',flds);
    writetable(tbl, fullfile(outdir,sprintf('results_summary_s%d.csv',s)), ...
        'WriteRowNames',true);
    searchTbl = array2table(search,'VariableNames',{'lambda','loglik','mQS','mCRPS'});
    writetable(searchTbl, fullfile(outdir,sprintf('lambda_search_s%d.csv',s)));

    fprintf('SUMMARY seed %d: testing NSE BMA=%.4f DBMA=%.4f | spread95 BMA=%.2f DBMA=%.2f | CRC BMA=%.4f DBMA=%.4f\n', ...
        s, T(2,14), T(4,14), T(2,9), T(4,9), T(2,18), T(4,18));
    fprintf('SAVED bma_results / dbma_results / results_summary / lambda_search for seed %d\n', s);
end
fprintf('\ndone %s\n', datestr(now));
end

% ------------------------------------------------------------------------- %
function val = eval_bma(method,D,y,options,a,b,output)
[val,~] = MODELAVG_eval(method,D,y,options,a,b,output);
val = postplot_wjb1(method,D,y,options,val);
val = finish_common(val,D,y,options);
end

function val = eval_dbma(D,y,options,a,b,output,lam)
val = MOD_DBMA2(D,y,options,a,b,output,lam);
val = postplot_DBMA(D,y,options,val);
val = finish_common(val,D,y,options);
end

function val = finish_common(val,D,y,options) %#ok<INUSD>
% CRC: column vector to avoid implicit expansion
XX = ([0.95:-0.05:0.05]*100)';
SBC = val.coverage';
val.CRC = 1 - sum((SBC-XX).^2)/sum((XX-mean(XX)).^2);
% DI from prediction matrix, normalized by observed discharge y
[~,ls2] = size(val.pred);
kk1 = 1; kk2 = ls2; die = zeros(ls2/2,1);
for i = 1:(ls2/2)
    pair = abs(val.pred(:,kk2)-val.pred(:,kk1))./y;
    die(i) = mean(pair,'omitnan');
    kk1 = kk1+1; kk2 = kk2-1;
end
val.DI = mean(die);
end

function v = metrics(val, S, idx_eval, periodMask)
% Corrected metric row (same conventions as fix_summary0/2), 24 columns.
names = {'mQS','mLS','mSS','mCRPS','mES','mRLBL_anal','mCv_anal', ...
         'coverage','spread','loglik','RMSE','R2','KGE', ...
         'NSE','REP','REV','ET','CRC','DI','HH','alpha1', ...
         'REP_abs','REV_abs','ET_abs'};
v = zeros(1,numel(names));
for i = 1:numel(names)
    n = names{i};
    if strcmp(n,'coverage')
        x = val.coverage(1)/100;
    elseif strcmp(n,'spread')
        x = mean(val.pred(:,end)-val.pred(:,1),'omitnan');
    elseif isfield(val,n)
        x = val.(n);
    else
        x = NaN;
    end
    if isempty(x), x = NaN; end
    v(i) = x(1);
end
% annual KGE / NSE / REP / REV / ET
YYeva = S(idx_eval,11);
yy = unique(YYeva(periodMask));
nse = zeros(numel(yy),1); ef = nse; ev = nse; et = nse;
kgeY = zeros(numel(yy),1);
for q = 1:numel(yy)
    fullMask = periodMask & (YYeva==yy(q));
    localMask = fullMask(periodMask);
    yyv = S(idx_eval(fullMask),10);
    pred = val.Ye(localMask);
    [nse(q),ef(q),ev(q),et(q)] = ErrAna1(yyv, pred, sum(localMask));
    mo=mean(yyv); ms=mean(pred); so=std(yyv); ss=std(pred);
    r=(mean(pred.*yyv)-ms*mo)/(ss*so);
    kgeY(q)=1-sqrt((r-1)^2+(ms/mo-1)^2+(ss/so-1)^2);
end
v(13) = mean(kgeY);   % KGE: yearly average (overrides whole-period value)
v(14) = mean(nse); v(15) = mean(ef); v(16) = mean(ev); v(17) = mean(et);
v(22) = mean(abs(ef)); v(23) = mean(abs(ev)); v(24) = mean(abs(et));
end

function results = run_test2_wjb_s7123()
% RUN_TEST2_WJB_S7123  Period-swap (test2) experiment for the MAIN seed s7123.
%
%   results = run_test2_wjb_s7123();
%
%   This is the main-seed counterpart of wjb/GNV4 SEED A4/run_test2_a4.m,
%   written in the same style.  It fills the gap that the four A4 seeds
%   (354317/129622/151438/631669) had a test2 run but the main seed did not.
%
% TEST2 design (identical to run_test2_a4.m):
%   old testing period (year >= 2008) becomes operational period 2 (op2)
%   old operational period (year <  2008) becomes testing period 2 (te2)
%   DBMA lambda is searched on op2 only, then fixed for op2 and te2
%   BMA weights are unchanged (cal output.ML)
%
%   All inputs are read only; existing cal/BMA/DBMA results are never
%   overwritten.  All outputs (tables, mat and any figures) are written
%   into THIS folder (wjb/TEST2).
%
% Outputs (all in wjb/TEST2):
%   bma_results_test2_s7123.mat
%   dbma_results_test2_s7123.mat
%   lambda_search_test2_s7123.csv
%   results_summary_test2_s7123.csv
%   kge_components_test2_s7123.csv
%   statistics_test2_s7123.csv
%   comparison_test2_s7123.csv

HERE     = fileparts(mfilename('fullpath'));        % .../wjb/46/TEST2
WJB_DIR  = fileparts(fileparts(HERE));              % .../wjb
DBMA_DIR = fileparts(WJB_DIR);                      % .../DBMA
MODULES  = fileparts(DBMA_DIR);                     % .../Modules and Data3
A4DIR    = fullfile(WJB_DIR,'GNV4 SEED A4');
DATAFILE = fullfile(A4DIR,'dataQwjb.txt');          % wjb top has no dataQwjb.txt
CALFILE  = fullfile(WJB_DIR,'cal_T12000_gnormal_V4_s7123.mat');

seed = 7123;
folder = 'wjb';

flds = {'mQS','mLS','mSS','mCRPS','mES','mRLBL_anal','mCv_anal', ...
        'coverage1','spread1','loglik','RMSE','R2','KGE', ...
        'NSE','REP','REV','ET','CRC','DI','HH','alpha1', ...
        'REP_abs','REV_abs','ET_abs', ...
        'KGE_alpha_std','KGE_beta_mean','KGE_r', ...
        'KGE_r_pearson','KGE_pearson'};

oldPath = pwd;
oldVis  = get(groot,'DefaultFigureVisible');
cd(tempdir);
set(groot,'DefaultFigureVisible','off');
cleanupPath = onCleanup(@() cd(oldPath)); %#ok<NASGU>
cleanupVis  = onCleanup(@() set(groot,'DefaultFigureVisible',oldVis)); %#ok<NASGU>
addpath(genpath(MODULES));

if ~exist(CALFILE,'file'), error('test2: missing %s',CALFILE); end
r = load(CALFILE);
if isfield(r,'output')
    output = r.output;
elseif isfield(r,'outF')
    output = r.outF;
else
    error('test2: cal has neither output nor outF.');
end

S = load(DATAFILE);
idx_eval = 5480:7670;
YYeva = S(idx_eval,11);
isOp2 = YYeva >= 2008;      % old testing -> operational 2
isTe2 = YYeva <  2008;      % old operational -> testing 2
a = zeros(1,9);
b = ones(1,9);
D_op2 = S(idx_eval(isOp2),1:9);  y_op2 = S(idx_eval(isOp2),10);
D_te2 = S(idx_eval(isTe2),1:9);  y_te2 = S(idx_eval(isTe2),10);

opts = struct();
opts.PDF      = 'gen_normal';
opts.VAR      = '4';
opts.TAU      = '2';
opts.alpha    = [0.05:0.05:0.95];
opts.print    = 'no';
opts.postproc = 'yes';

fprintf('\n=== test2 MAIN seed %d ===\n',seed);
fprintf('baseline ML size=%s, loglik(cal)=%.4f\n', ...
    mat2str(size(output.ML)),output.loglik);

fprintf('computing BMA op2 (n=%d)...\n',numel(y_op2));
bmaOp2 = eval_bma(D_op2,y_op2,opts,a,b,output);
fprintf('computing BMA te2 (n=%d)...\n',numel(y_te2));
bmaTe2 = eval_bma(D_te2,y_te2,opts,a,b,output);

lams = 0.1:0.1:0.9;
fprintf('DBMA lambda search on op2...\n');
search = zeros(numel(lams),4);
for j = 1:numel(lams)
    vj = MOD_DBMA2(D_op2,y_op2,opts,a,b,output,lams(j));
    search(j,:) = [lams(j) vj.loglik vj.mQS vj.mCRPS];
end
[~,best] = max(search(:,2));
lamStar = search(best,1);
fprintf('lambda*_test2 = %.2f (loglik=%.4f)\n', ...
    lamStar,search(best,2));

fprintf('computing DBMA op2 (lambda=%.2f)...\n',lamStar);
dbmaOp2 = eval_dbma(D_op2,y_op2,opts,a,b,output,lamStar);
fprintf('computing DBMA te2 (lambda=%.2f)...\n',lamStar);
dbmaTe2 = eval_dbma(D_te2,y_te2,opts,a,b,output,lamStar);

save(fullfile(HERE,sprintf('bma_results_test2_s%d.mat',seed)), ...
    'bmaOp2','bmaTe2','opts');
save(fullfile(HERE,sprintf('dbma_results_test2_s%d.mat',seed)), ...
    'dbmaOp2','dbmaTe2','lamStar','search','opts');

res    = {bmaOp2,bmaTe2,dbmaOp2,dbmaTe2};
masks  = {isOp2,isTe2,isOp2,isTe2};
models = {'BMA';'BMA';'DBMA';'DBMA'};
periods = {'op2';'te2';'op2';'te2'};
T = zeros(4,numel(flds));
for j = 1:4
    T(j,:) = metrics(res{j},S,idx_eval,masks{j});
end

tbl = array2table(T,'VariableNames',flds);
tbl = addvars(tbl,repmat({folder},4,1),'Before',1, ...
    'NewVariableNames','folder');
tbl = addvars(tbl,repmat(seed,4,1),'After','folder', ...
    'NewVariableNames','seed');
tbl = addvars(tbl,models,'After','seed', ...
    'NewVariableNames','model');
tbl = addvars(tbl,periods,'After','model', ...
    'NewVariableNames','period');
writetable(tbl,fullfile(HERE,sprintf('results_summary_test2_s%d.csv',seed)));

ktbl = table();
for j = 1:4
    ktbl = [ktbl; kge_row(folder,seed,models{j},periods{j},res{j}, ...
        S(idx_eval(masks{j}),10))]; %#ok<AGROW>
end
writetable(ktbl,fullfile(HERE,sprintf('kge_components_test2_s%d.csv',seed)));

searchTbl = array2table(search, ...
    'VariableNames',{'lambda','loglik','mQS','mCRPS'});
searchTbl = addvars(searchTbl,repmat({folder},numel(lams),1), ...
    'Before',1,'NewVariableNames','folder');
searchTbl = addvars(searchTbl,repmat(seed,numel(lams),1), ...
    'After','folder','NewVariableNames','seed');
searchTbl = addvars(searchTbl,repmat(lamStar,numel(lams),1), ...
    'After','seed','NewVariableNames','lamStar');
writetable(searchTbl, ...
    fullfile(HERE,sprintf('lambda_search_test2_s%d.csv',seed)));

results.summary = tbl;
results.kge     = ktbl;
results.search  = searchTbl;
results.stats   = make_stats(tbl);

writetable(tbl,fullfile(HERE,sprintf('comparison_test2_s%d.csv',seed)));
writetable(results.stats,fullfile(HERE,sprintf('statistics_test2_s%d.csv',seed)));

fprintf('\ntest2 MAIN seed done: %s\n',datestr(now));
fprintf('all outputs written in %s\n',HERE);
end

% ------------------------------------------------------------------------- %
function val = eval_bma(D,y,opts,a,b,output)
[val,~] = MODELAVG_eval('bma',D,y,opts,a,b,output);
val = postplot_wjb1('bma',D,y,opts,val);
val = finish_common(val,D,y,opts);
end

% ------------------------------------------------------------------------- %
function val = eval_dbma(D,y,opts,a,b,output,lam)
val = MOD_DBMA2(D,y,opts,a,b,output,lam);
val = postplot_DBMA(D,y,opts,val);
val = finish_common(val,D,y,opts);
end

% ------------------------------------------------------------------------- %
function val = finish_common(val,D,y,opts) %#ok<INUSD>
XX = ([0.95:-0.05:0.05]*100)';
SBC = val.coverage';
val.CRC = 1 - sum((SBC-XX).^2)/sum((XX-mean(XX)).^2);

[~,ls2] = size(val.pred);
kk1 = 1;
kk2 = ls2;
die = zeros(ls2/2,1);
for i = 1:(ls2/2)
    pair = abs(val.pred(:,kk2)-val.pred(:,kk1))./y;
    die(i) = mean(pair,'omitnan');
    kk1 = kk1 + 1;
    kk2 = kk2 - 1;
end
val.DI = mean(die);
end

% ------------------------------------------------------------------------- %
function v = metrics(val,S,idx_eval,periodMask)
names = {'mQS','mLS','mSS','mCRPS','mES','mRLBL_anal','mCv_anal', ...
         'coverage','spread','loglik','RMSE','R2','KGE', ...
         'NSE','REP','REV','ET','CRC','DI','HH','alpha1', ...
         'REP_abs','REV_abs','ET_abs', ...
         'KGE_alpha_std','KGE_beta_mean','KGE_r', ...
         'KGE_r_pearson','KGE_pearson'};

obs = S(idx_eval(periodMask),10);
sim = val.Ye(:);
[alpha_std,beta_mean,r,KGE,r_pearson,KGE_pearson] = ...
    kge_parts(obs(:),sim(:));
extra = [alpha_std beta_mean r KGE r_pearson KGE_pearson];

v = zeros(1,numel(names));
for i = 1:numel(names)
    n = names{i};
    if strcmp(n,'coverage')
        x = val.coverage(1)/100;
    elseif strcmp(n,'spread')
        x = mean(val.pred(:,end)-val.pred(:,1),'omitnan');
    elseif i > 24
        x = extra(i-24);
    elseif isfield(val,n)
        x = val.(n);
    else
        x = NaN;
    end
    if isempty(x), x = NaN; end
    v(i) = x(1);
end

YYeva = S(idx_eval,11);
yy = unique(YYeva(periodMask));
nse = zeros(numel(yy),1);
ef = nse;
ev = nse;
et = nse;
kgeY = zeros(numel(yy),1);
for q = 1:numel(yy)
    fullMask = periodMask & (YYeva == yy(q));
    localMask = fullMask(periodMask);
    yyv = S(idx_eval(fullMask),10);
    pred = val.Ye(localMask);
    [nse(q),ef(q),ev(q),et(q)] = ErrAna1(yyv,pred,sum(localMask));
    mo=mean(yyv); ms=mean(pred); so=std(yyv); ss=std(pred);
    r=(mean(pred.*yyv)-ms*mo)/(ss*so);
    kgeY(q)=1-sqrt((r-1)^2+(ms/mo-1)^2+(ss/so-1)^2);
end
v(13) = mean(kgeY);   % KGE: yearly average (overrides whole-period value)
v(14) = mean(nse);
v(15) = mean(ef);
v(16) = mean(ev);
v(17) = mean(et);
v(22) = mean(abs(ef));
v(23) = mean(abs(ev));
v(24) = mean(abs(et));
end

% ------------------------------------------------------------------------- %
function ktbl = kge_row(folder,seed,model,period,val,obs)
sim = val.Ye(:);
obs = obs(:);
n = numel(obs);
[alpha_std,beta_mean,r,KGE,r_pearson,KGE_pearson] = ...
    kge_parts(obs,sim);
ktbl = table({folder},seed,{model},{period},n, ...
    alpha_std,beta_mean,r,KGE,r_pearson,KGE_pearson, ...
    'VariableNames',{'folder','seed','model','period','n', ...
    'alpha_std','beta_mean','r','KGE','r_pearson','KGE_pearson'});
end

% ------------------------------------------------------------------------- %
function [alpha_std,beta_mean,r,KGE,r_pearson,KGE_pearson] = ...
    kge_parts(obs,sim)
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
r = (mean(sim .* obs) - ms * mo) / (so * ss);
KGE = 1 - sqrt((r-1)^2 + (alpha_std-1)^2 + (beta_mean-1)^2);

covPearson = sum((obs-mo).*(sim-ms)) / (m-1);
r_pearson = covPearson / (so * ss);
KGE_pearson = 1 - sqrt((r_pearson-1)^2 + ...
    (alpha_std-1)^2 + (beta_mean-1)^2);
end

% ------------------------------------------------------------------------- %
function statsTbl = make_stats(T)
skip = {'folder','seed','model','period'};
metricVars = setdiff(T.Properties.VariableNames,skip,'stable');
models = {'BMA';'DBMA'};
periods = {'op2';'te2'};

folderC = {};
modelC = {};
periodC = {};
metricC = {};
meanV = [];
sdV = [];
minV = [];
maxV = [];
rangeV = [];
nSeedV = [];

for mi = 1:numel(models)
    for pi = 1:numel(periods)
        sel = strcmp(T.model,models{mi}) & strcmp(T.period,periods{pi});
        for vi = 1:numel(metricVars)
            x = T.(metricVars{vi})(sel);
            x = x(isfinite(x));
            if isempty(x), continue; end
            folderC{end+1,1} = 'test2'; %#ok<AGROW>
            modelC{end+1,1} = models{mi}; %#ok<AGROW>
            periodC{end+1,1} = periods{pi}; %#ok<AGROW>
            metricC{end+1,1} = metricVars{vi}; %#ok<AGROW>
            meanV(end+1,1) = mean(x); %#ok<AGROW>
            sdV(end+1,1) = std(x); %#ok<AGROW>
            minV(end+1,1) = min(x); %#ok<AGROW>
            maxV(end+1,1) = max(x); %#ok<AGROW>
            rangeV(end+1,1) = max(x)-min(x); %#ok<AGROW>
            nSeedV(end+1,1) = numel(x); %#ok<AGROW>
        end
    end
end

statsTbl = table(folderC,modelC,periodC,metricC,nSeedV,meanV,sdV, ...
    minV,maxV,rangeV,'VariableNames', ...
    {'experiment','model','period','metric','nSeed','meanVal','sdVal', ...
     'minVal','maxVal','rangeVal'});
end

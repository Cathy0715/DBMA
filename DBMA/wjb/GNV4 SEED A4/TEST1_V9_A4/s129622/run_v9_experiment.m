function V9 = run_v9_experiment()
% RUN_V9_EXPERIMENT  Self-contained TEST1_V9 perturbation experiment.
%
%   V9 = run_v9_experiment()
%
% This script lives INSIDE the TEST1_V9 result folder so the experiment is
% fully reproducible from that folder alone.  It reads the frozen baseline
% results from the parent wjb folder:
%     GNV4 SEED A4\seedN\dbma_results_s<seed>.mat -> lamStar, options, dbmaTe
%     GNV4 SEED A4\seedN\bma_results_s<seed>.mat  -> bmaTe baseline
%     GNV4 SEED A4\seedN\cal_gnormal_V4_s<seed>.mat -> output.ML (frozen weights)
%   together with the raw data <A4>\dataQwjb.txt (deterministic members M1-M9
%   and the observed discharge y).
%
% The observed discharge in the verification period is perturbed with the
% 28 V9 scenarios (BASE + D1-D9 + W1-W9 + B1-B9, delta step 0.10).  The
% B family uses the POOLED three-year median of the verification period as
% the single direction threshold (all metrics are pooled 3-year statistics,
% so a pooled direction rule is used).  The calibration output.ML,
% deterministic ensemble, lambda* = 0.30 and BMA static weights are frozen.
% For every scenario the script recomputes:
%   (1) pooled 3-year NSE and annual NSE of each original member M1-M9;
%   (2) BMA and DBMA test-period metrics against the perturbed discharge.
%
% NO FIGURES ARE PRODUCED HERE.  The plotting calls inside postplot_wjb1 /
% postplot_DBMA (time series, PQQ plot, prediction-interval plot) are
% replaced by computation-only equivalents (alpha1, HH, coverage, ...).
% Heatmaps are produced separately by DrawHeat.m.
%
% Everything (BASE and all scenarios: perturbed discharge + all metrics) is
% saved into V9.mat in this same folder.

HERE     = fileparts(mfilename('fullpath'));   % .../wjb/GNV4 SEED A4/TEST1_V9_A4/s<seed>
[~,seedTag] = fileparts(HERE);                 % s354317 / s129622 / ...
RESROOT  = fileparts(HERE);                    % .../TEST1_V9_A4
SEEDROOT = fileparts(RESROOT);                 % .../GNV4 SEED A4 (inside wjb)
WJB_DIR  = fileparts(SEEDROOT);                % .../wjb
DBMADIR  = fileparts(WJB_DIR);                 % .../DBMA (algorithm functions only)
MODULES  = fileparts(DBMADIR);                 % .../Modules and Data3
DATAFILE = fullfile(SEEDROOT,'dataQwjb.txt');  % A4-local data copy
addpath(genpath(MODULES));

% locate this seed's original result folder (seed1..seed4) by its result file
seedFolder = '';
dd = dir(fullfile(SEEDROOT,'seed*'));
for k=1:numel(dd)
    if exist(fullfile(SEEDROOT,dd(k).name,['dbma_results_' seedTag '.mat']),'file')==2
        seedFolder = fullfile(SEEDROOT,dd(k).name); break;
    end
end
if isempty(seedFolder)
    error('run_v9_a4:seedNotFound','No dbma_results_%s.mat under %s',seedTag,SEEDROOT);
end
OUTFILE = fullfile(HERE,'V9.mat');

fprintf('\n============================================================\n');
fprintf('run_v9_experiment  %s\n',datestr(now));
fprintf('folder  = %s\n',HERE);
fprintf('output  = %s\n',OUTFILE);
fprintf('============================================================\n');

% ---------------- frozen baseline from wjb base results --------------------
dbBase  = load(fullfile(seedFolder,['dbma_results_' seedTag '.mat']));
bmBase  = load(fullfile(seedFolder,['bma_results_' seedTag '.mat']));
calBase = load(fullfile(seedFolder,['cal_gnormal_V4_' seedTag '.mat']));
lamStar = dbBase.lamStar;
options = dbBase.options;
options.print = 'no'; options.postproc = 'yes';
output  = calBase.output;                % frozen BMA weights ML from this seed's cal
method  = 'bma';
a = zeros(1,9); b = ones(1,9);

% ---------------- raw data: M1-M9 forecasts and observed y -----------------
S = load(DATAFILE);
idx_eval = 5480:7670;
YYeva = S(idx_eval,11);
isTe  = YYeva >= 2008;
D_te  = S(idx_eval(isTe),1:9);           % M1-M9 deterministic forecasts
y_te  = S(idx_eval(isTe),10);            % observed discharge (to be perturbed)
Y_te  = YYeva(isTe);
years = sort(unique(Y_te));
n = numel(y_te);

fprintf('n(te)=%d  years=%s  lamStar=%.2f  M=%d\n', ...
    n,mat2str(years'),lamStar,size(D_te,2));

% ---------------- 28 scenarios (BASE + D + W + B) -------------------------
deltas  = 0.10:0.10:0.90;
q50pool = median(y_te);          % single pooled 3-year median for B family
fprintf('pooled median = %.4f (nPos=%d nNeg=%d)\n',q50pool, ...
    sum(y_te>=q50pool),sum(y_te<q50pool));
scen = define_scenarios(deltas,y_te,q50pool);
nScen = numel(scen);

% ---------------- BASE cross-check against stored base result -------------
bmaBASE  = eval_bma(method,D_te,y_te,options,a,b,output);
dbmaBASE = eval_dbma(D_te,y_te,options,a,b,output,lamStar);
fprintf('BASE check: recomputed DBMA mCRPS=%.6f  stored=%.6f  | BMA mCRPS=%.6f  stored=%.6f\n', ...
    dbmaBASE.mCRPS, dbBase.dbmaTe.mCRPS, bmaBASE.mCRPS, bmBase.bmaTe.mCRPS);

% ---------------- metric field lists --------------------------------------
flds = {'mQS','mLS','mSS','mCRPS','mES','mRLBL_anal','mCv_anal', ...
        'coverage1','spread1','loglik','RMSE','R2','KGE', ...
        'NSE','REP','REV','ET','CRC','DI','HH','alpha1', ...
        'REP_abs','REV_abs','ET_abs'};
kflds = {'alpha_std','beta_mean','r','KGE_check'};
annFlds = {'mQS','mLS','mSS','mCRPS','mES','mRLBL_anal','mCv_anal','coverage1', ...
           'loglik','RMSE','R2','KGE','NSE','REP','REV','ET','CRC','DI','alpha1', ...
           'REP_abs','REV_abs','ET_abs','alpha_std','beta_mean','r','KGE_check'};

% ---------------- accumulate results --------------------------------------
obsRows  = cell(nScen*n,7);
memRows  = cell(nScen*9,7);
metRows  = cell(nScen*2,2+numel(flds)+numel(kflds));
annRows  = cell(nScen*2*numel(years),3+numel(annFlds));
iO=0; iM=0; iT=0; iA=0;
ypertCell = cell(nScen,1);
yfacCell  = cell(nScen,1);
YeBmaCell = cell(nScen,1);
YeDbmaCell= cell(nScen,1);

for sc=1:nScen
    name  = scen(sc).name;
    yfac  = scen(sc).yfac;
    yp    = y_te .* yfac;
    ypertCell{sc} = yp;
    yfacCell{sc}  = yfac;

    fprintf('\n[%2d/%2d] %-5s %-10s delta=%.2f\n',sc,nScen,name,scen(sc).mode,scen(sc).delta);

    % ---- M1-M9 NSE: pooled 3 years + annual ----
    sst = sum((yp-mean(yp)).^2);
    failPool = 0;
    for k=1:9
        npool = 1 - sum((D_te(:,k)-yp).^2)/sst;
        nann = zeros(1,numel(years));
        for q=1:numel(years)
            msk = (Y_te==years(q));
            yy = yp(msk);
            nann(q) = 1 - sum((D_te(msk,k)-yy).^2)/sum((yy-mean(yy)).^2);
        end
        if npool < 0, failPool = failPool + 1; end
        iM = iM + 1;
        memRows(iM,:) = {name,k,npool,nann(1),nann(2),nann(3),double(npool<0)};
    end
    fprintf('   pooled NSE<0 members = %d/9\n',failPool);

    % ---- BMA / DBMA metrics against perturbed discharge ----
    bv = eval_bma(method,D_te,yp,options,a,b,output);
    dv = eval_dbma(D_te,yp,options,a,b,output,lamStar);
    YeBmaCell{sc}  = bv.Ye;
    YeDbmaCell{sc} = dv.Ye;

    for mm=1:2
        if mm==1, mdl='BMA';  val=bv; else, mdl='DBMA'; val=dv; end
        f = metrics_full(val,yp,Y_te);
        kc = kge_comp(yp,val.Ye);
        % KGE as a yearly average (same convention as NSE).
        ky = zeros(numel(years),1);
        for qy=1:numel(years)
            msk_y=(Y_te==years(qy));
            kcy=kge_comp(yp(msk_y),val.Ye(msk_y));
            ky(qy)=kcy(4);
        end
        f(13) = mean(ky);          % KGE yearly average
        kc(4) = mean(ky);          % KGE_check yearly average
        iT = iT + 1;
        metRows(iT,:) = [{name,mdl},num2cell(f),num2cell(kc)];
        for q=1:numel(years)
            msk = (Y_te==years(q));
            va = metrics_annual(val,yp,msk);
            kca = kge_comp(yp(msk),val.Ye(msk));
            iA = iA + 1;
            annRows(iA,:) = [{name,mdl,years(q)},num2cell(va(1:22)),num2cell(kca)];
        end
    end

    for j=1:n
        iO = iO + 1;
        obsRows(iO,:) = {name,j,Y_te(j),y_te(j),yp(j),yfac(j),scen(sc).delta};
    end
end

% ---------------- assemble tables -----------------------------------------
scenTbl = table({scen.name}',{scen.mode}',[scen.delta]', ...
    cellfun(@min,ypertCell),cellfun(@max,ypertCell), ...
    'VariableNames',{'scenario','mode','delta','y_pert_min','y_pert_max'});
obsTbl = cell2table(obsRows,'VariableNames', ...
    {'scenario','day_index','year','y_original','y_pert','yfac','delta'});
memTbl = cell2table(memRows,'VariableNames', ...
    {'scenario','member','NSE_pooled','NSE_2008','NSE_2009','NSE_2010','failed_pooled'});
metTbl = cell2table(metRows,'VariableNames', ...
    [{'scenario','model'},flds,kflds]);
annTbl = cell2table(annRows,'VariableNames', ...
    [{'scenario','model','year'},annFlds]);

V9 = struct();
V9.info = struct('experiment','test1_v9_a4', ...
    'seed',seedTag,'lambda_frozen',lamStar, ...
    'delta_ladder','0.10:0.10:0.90', ...
    'direction_rule','pooled 3-year median of verification period', ...
    'pooled_median',q50pool, ...
    'plotting','disabled: computation only (heatmaps by DrawHeat.m)', ...
    'n_scenarios',nScen,'n_days',n, ...
    'source_dbma',fullfile(seedFolder,['dbma_results_' seedTag '.mat']), ...
    'source_bma',fullfile(seedFolder,['bma_results_' seedTag '.mat']), ...
    'source_cal',fullfile(seedFolder,['cal_gnormal_V4_' seedTag '.mat']), ...
    'source_data',DATAFILE, ...
    'created',datestr(now));
V9.scenarios = scenTbl;
V9.observed  = obsTbl;
V9.member_nse = memTbl;
V9.metrics    = metTbl;
V9.metrics_annual = annTbl;
V9.raw = struct('y_original',y_te,'year',Y_te,'D_M1_M9',D_te, ...
    'yfac_all',{yfacCell},'ypert_all',{ypertCell}, ...
    'Ye_BMA_all',{YeBmaCell},'Ye_DBMA_all',{YeDbmaCell});

save(OUTFILE,'V9','-v7.3');
fprintf('\nSAVED %s\n',OUTFILE);
fprintf('rows: observed=%d  member_nse=%d  metrics=%d  metrics_annual=%d\n', ...
    height(obsTbl),height(memTbl),height(metTbl),height(annTbl));
end

% ========================================================================= %
function scen = define_scenarios(deltas,y,q50pool)
n = numel(y);
% B family: ONE pooled three-year median decides the direction for all days.
signVec = ones(n,1);
signVec(y < q50pool) = -1;
q50Vec  = repmat(q50pool,n,1);
one = ones(n,1); negone = -one; nanq = nan(n,1);
scen(1) = mk('BASE','base',0,zeros(n,1),one,nanq);
for i=1:numel(deltas)
    d = deltas(i);
    scen(end+1) = mk(sprintf('D%d',i),sprintf('C_dry_%03d',round((1-d)*100)),d,negone,1-d*one,nanq); %#ok<AGROW>
end
for i=1:numel(deltas)
    d = deltas(i);
    scen(end+1) = mk(sprintf('W%d',i),sprintf('C_wet_%03d',round((1+d)*100)),d,one,1+d*one,nanq); %#ok<AGROW>
end
for i=1:numel(deltas)
    d = deltas(i);
    scen(end+1) = mk(sprintf('B%d',i),sprintf('STATE_POOLED_%03d',round(d*100)), ...
        d,signVec,1+d*signVec,q50Vec); %#ok<AGROW>
end
end

function s = mk(name,mode,delta,signVec,yfac,q50)
s.name = name; s.mode = mode; s.delta = delta;
s.sign = signVec; s.yfac = yfac; s.q50 = q50;
s.nPos = sum(signVec>0); s.nNeg = sum(signVec<0);
end

% ------------------------------------------------------------------------- %
function val = eval_bma(method,D,y,options,a,b,output)
[val,~] = MODELAVG_eval(method,D,y,options,a,b,output);
val = quiet_postplot(y,val,options);   % was postplot_wjb1 (figures disabled)
val = finish_common(val,D,y,options);
end

function val = eval_dbma(D,y,options,a,b,output,lam)
val = MOD_DBMA2(D,y,options,a,b,output,lam);
val = quiet_postplot(y,val,options);   % was postplot_DBMA (figures disabled)
val = finish_common(val,D,y,options);
end

function val = quiet_postplot(y,val,options) %#ok<INUSD>
% Computation-only replacement for postplot_wjb1 / postplot_DBMA.
% Those functions open 3 figures each (ensemble snapshot, PQQ plot,
% prediction interval).  Here ONLY the two scalar fields they compute
% are kept so that every V9 metric stays numerically identical:
%   alpha1 = 1 - 2*mean|ECDF(y) - RankP(y)|   (PIT-based reliability)
%   HH     = Kolmogorov-Smirnov test decision on PIT uniformity
[PER1] = RankP(y);                 % theoretical-uniform ranks
PER2   = val.cdf_Y;                % PIT values of observations
PPA = sort(PER1); PPB = sort(PER2);
val.alpha1 = 1 - 2*sum(abs(PPA-PPB))/numel(PPA);
[HH,~] = kstest(PPB,[PPB,unifcdf(PPB)],0.05);
val.HH = HH(1,1);
end

function val = finish_common(val,D,y,options) %#ok<INUSD>
XX = ([0.95:-0.05:0.05]*100)';
SBC = val.coverage(:);
val.CRC = 1 - sum((SBC-XX).^2)/sum((XX-mean(XX)).^2);
[~,ls2] = size(val.pred);
kk1=1; kk2=ls2; die=zeros(ls2/2,1);
for i=1:(ls2/2)
    pair = abs(val.pred(:,kk2)-val.pred(:,kk1))./y;
    die(i) = mean(pair,'omitnan');
    kk1=kk1+1; kk2=kk2-1;
end
val.DI = mean(die);
end

% ------------------------------------------------------------------------- %
function v = metrics_full(val,y_pert,YY)
names = {'mQS','mLS','mSS','mCRPS','mES','mRLBL_anal','mCv_anal', ...
         'coverage','spread','loglik','RMSE','R2','KGE', ...
         'NSE','REP','REV','ET','CRC','DI','HH','alpha1', ...
         'REP_abs','REV_abs','ET_abs'};
v = zeros(1,numel(names));
for i=1:numel(names)
    n = names{i};
    if strcmp(n,'coverage'), x = val.coverage(1)/100;
    elseif strcmp(n,'spread'), x = mean(val.pred(:,end)-val.pred(:,1),'omitnan');
    elseif isfield(val,n), x = val.(n);
    else, x = NaN;
    end
    if isempty(x), x = NaN; end
    v(i) = x(1);
end
YY = YY(:);
yy = unique(YY);
ye = val.Ye(:);
nse=zeros(numel(yy),1); ef=nse; ev=nse; et=nse;
for q=1:numel(yy)
    msk = (YY==yy(q));
    [nse(q),ef(q),ev(q),et(q)] = ErrAna1(y_pert(msk),ye(msk),sum(msk));
end
v(14)=mean(nse); v(15)=mean(ef); v(16)=mean(ev); v(17)=mean(et);
v(22)=mean(abs(ef)); v(23)=mean(abs(ev)); v(24)=mean(abs(et));
end

function v = metrics_annual(val,y_pert,mask)
y = y_pert(mask);
pred = val.pred(mask,:);
ye = val.Ye(mask);
na = size(pred,2)/2;
cov = zeros(na,1); die = zeros(na,1);
for i=1:na
    lo = pred(:,i); hi = pred(:,2*na-(i-1));
    cov(i) = 100*mean((lo<y)&(y<hi));
    die(i) = mean(abs(hi-lo)./y,'omitnan');
end
XX = ([0.95:-0.05:0.05]*100)';
crc = 1 - sum((cov-XX).^2)/sum((XX-mean(XX)).^2);
rlbl = rel_score(val.cdf_Y(mask));
r2 = 1 - sum((y-ye).^2)/sum((y-mean(y)).^2);
rmse = sqrt(mean((y-ye).^2));
kc = kge_comp(y,ye);
[nse,ef,ev,et] = ErrAna1(y,ye,numel(y));
v = [mean(val.QS(mask)), mean(val.LS(mask)), mean(val.SS(mask)), ...
     mean(val.CRPS(mask)), mean(val.ES(mask)), rlbl, ...
     mean(sqrt(val.var_mix(mask))./val.mu_mix(mask)), cov(1), ...
     sum(log(val.pdf_Y(mask))), rmse, r2, kc(4), nse, ef, ev, et, crc, ...
     mean(die), 1-rlbl, abs(ef), abs(ev), abs(et), kc(1), kc(2), kc(3), kc(4)];
end

function r = rel_score(c)
c = c(:); n = numel(c);
eCDF = sort(c);
uCDF = (1:n)'./n;
r = 2/n*sum(abs(uCDF-eCDF));
end

function k = kge_comp(y,s)
ok = isfinite(y) & isfinite(s);
y = y(ok); s = s(ok);
mo=mean(y); ms=mean(s); so=std(y); ss=std(s);
alpha = ss/so;
beta  = ms/mo;
r = (mean(s.*y)-ms*mo)/(ss*so);
KGE = 1 - sqrt((r-1)^2+(alpha-1)^2+(beta-1)^2);
k = [alpha beta r KGE];
end

function compute_bma_dbma_Leaf(tag)
% COMPUTE_BMA_DBMA_LEAF  BMA/DBMA evaluation for the Leaf River case study.
%
%   compute_bma_dbma_Leaf()                       % default: manuscript setup (lognormal V4, s46802)
%   compute_bma_dbma_Leaf('lognormal_V4_s46802')  % one calibration file
%   compute_bma_dbma_Leaf({'normal_V3_s13456','gev_V4_s34680'})   % several
%   compute_bma_dbma_Leaf(46802)                  % bare seed -> lognormal V4 tag
%
% Reads <HERE>/cal_<tag>.mat (produced by leaf_run_all.m; the manuscript-
% selected lognormal V4 cal is kept here, all 12 configs also live in the
% <HERE>/Leaf T12000 subfolder) and evaluates BMA and DBMA on the
% calibration, operational and testing periods.
% The DBMA lambda is searched ONLY on the operational period by maximizing
% loglik (Eq. 13); one fixed lambda is then used for all three periods.
%
% LEAF-SPECIFIC differences from compute_bma_dbma_wjb:
%   - data : discharge.txt is 13150 x 9.  Cols 1:8 = 8 ensemble members,
%            col 9 = observation.  There is NO year column (WJB has col 11).
%   - periods: exactly the three consecutive blocks stated in the manuscript
%            (independent-verification section) and in the original leaf
%            scripts BMA_cal_Leaf.m / BMA_eva_Leaf.m / DBMA_ex_line.m:
%              calibration  = days      1 -  7890  (60%)  static BMA weights
%              operational  = days   7891 - 10520  (20%)  tune shrinkage lambda
%              testing      = days  10521 - 13150  (20%)  independent validation
%            (7891:13150 is the eval block, split 2630/2630 = the two 20% parts.)
%   - bias correction: Leaf DOES apply OLS linear correction (a,b) to the
%            evaluation ensemble.  It is performed INSIDE MODELAVG_eval_line
%            and MOD_DBMA2_line, so raw cols 1:8 are passed in together with
%            a,b read from the cal file.  (WJB passes a=0,b=1: no correction.)
%   - downstream: MODELAVG_eval_line / MOD_DBMA2_line (WJB uses MODELAVG_eval
%            / MOD_DBMA2, whose correction block is commented out).
%   - metrics: no annual NSE/REP/REV/ET block (needs the missing year column).
%
% Paths are derived from this file via mfilename:
%   HERE    = <this file's folder>            (Leaf)
%   DBM     = parent of HERE                   (DBMA: discharge.txt, modules)
%   SUBDIR  = <HERE>/Leaf T12000               (other 12 configs)
%   MODULES = parent of DBM                    (Modules and Data3)
%
% OUTPUT (into <HERE>, suffixed by <tag>):
%   bma_results_<tag>.mat, dbma_results_<tag>.mat,
%   results_summary_<tag>.csv, lambda_search_<tag>.csv,
%   period_comparison_<tag>.csv

% ---------------- relative paths ----------------
HERE    = fileparts(mfilename('fullpath'));
DBM     = fileparts(HERE);
SUBDIR  = fullfile(HERE,'Leaf T12000');      % backup source for other configs
MODULES = fileparts(DBM);
LEAFDIR = HERE;

if ~exist(LEAFDIR,'dir')
    error('compute_bma_dbma_Leaf:missingDir','Leaf folder not found: %s',LEAFDIR);
end
addpath(genpath(MODULES));
set(groot,'DefaultFigureVisible','off');

fprintf('\n============================================================\n');
fprintf('compute_bma_dbma_Leaf  %s\n', datestr(now));
fprintf('HERE    = %s\n', HERE);
fprintf('LEAFDIR = %s\n', LEAFDIR);
fprintf('============================================================\n');

% ---------------- which calibration file(s) ----------------
if nargin < 1 || isempty(tag)
    tag = {'lognormal_V4_s46802'};       % manuscript-selected configuration
elseif isnumeric(tag)
    tag = {sprintf('lognormal_V4_s%d',tag)};
elseif ischar(tag)
    tag = {tag};
end

% Leaf metric columns (17).  No NSE/REP/REV/ET -- those need a year column.
flds = {'mQS','mLS','mSS','mCRPS','mES','mRLBL_anal','mCv_anal', ...
        'coverage1','spread1','loglik','RMSE','R2','KGE','CRC','DI', ...
        'HH','alpha1'};

% Period boundaries from the manuscript / original leaf scripts (fixed).
% These are explicit day indices -- do NOT derive them from a fraction.
idx_cal = 1:7890;      % calibration  (60%), static BMA weights
idx_op  = 7891:10520;  % operational  (20%), tune lambda
idx_te  = 10521:13150; % testing      (20%), independent validation

% fallback data source; cal file usually carries its own S
dataFile = fullfile(DBM,'discharge.txt');
S0 = [];
if exist(dataFile,'file'), S0 = load(dataFile); end

for ti = 1:numel(tag)
    tg = tag{ti};
    % Prefer the cal next to this program (<LEAFDIR>, where the selected
    % lognormal V4 cal is kept); fall back to the 12-config subfolder.
    calFile = fullfile(LEAFDIR,['cal_' tg '.mat']);
    if ~exist(calFile,'file') && exist(SUBDIR,'dir')
        alt = fullfile(SUBDIR,['cal_' tg '.mat']);
        if exist(alt,'file'), calFile = alt; end
    end
    if ~exist(calFile,'file')
        fprintf('SKIP %s (cal not found: %s)\n',tg,calFile); continue;
    end
    r = load(calFile);

    % Accept both cal layouts: top-level 'output' (leaf_run_all.m), 'outF'.
    if isfield(r,'output')
        output = r.output;
    elseif isfield(r,'outF')
        output = r.outF;
    else
        fprintf('SKIP %s (cal has neither .output nor .outF)\n',tg); continue;
    end
    method = 'bma';
    if isfield(r,'method'), method = r.method; end
    if isfield(r,'options')
        options = r.options;
    else
        fprintf('SKIP %s (cal has no options)\n',tg); continue;
    end
    options.print    = 'no';
    options.postproc = 'yes';

    % ---- data: prefer the S saved inside the cal file --------------------
    if isfield(r,'S') && ~isempty(r.S)
        S = r.S;
    elseif ~isempty(S0)
        S = S0;
    else
        error('compute_bma_dbma_Leaf:noData','no discharge data for %s',tg);
    end
    % Sanity check: the cal file must use the same period definition.
    if isfield(r,'idx_cal') && ~isempty(r.idx_cal)
        assert(isequal(r.idx_cal(:)',idx_cal), ...
            'compute_bma_dbma_Leaf:periodMismatch', ...
            'cal idx_cal differs from manuscript calibration block');
    end
    if isfield(r,'idx_eval') && ~isempty(r.idx_eval)
        assert(isequal(r.idx_eval(:)',[idx_op idx_te]), ...
            'compute_bma_dbma_Leaf:periodMismatch', ...
            'cal idx_eval differs from manuscript operational+testing blocks');
    end

    % raw ensemble (cols 1:8) + observation (col 9).  a,b are applied INSIDE
    % MODELAVG_eval_line / MOD_DBMA2_line -- never pre-correct here.
    D_cal = S(idx_cal,1:8);  y_cal = S(idx_cal,9);
    D_op  = S(idx_op ,1:8);  y_op  = S(idx_op ,9);
    D_te  = S(idx_te ,1:8);  y_te  = S(idx_te ,9);
    if isfield(r,'a') && isfield(r,'b')
        a = r.a; b = r.b;                % OLS coefficients from calibration
    else
        a = zeros(1,8); b = ones(1,8);   % fallback: no correction
    end

    fprintf('\n=== %s ===\n', tg);
    fprintf('cal file : %s\n', calFile);
    fprintf('baseline ML size=%s, loglik(cal)=%.6f\n', ...
        mat2str(size(output.ML)), output.loglik);
    if isfield(r,'meta') && isfield(r.meta,'window')
        fprintf('cal MAP window = %s\n', r.meta.window);
    end
    fprintf('bias correction a=%s  b=%s\n', mat2str(a), mat2str(b));
    fprintf('n(cal)=%d  n(op)=%d  n(te)=%d\n', ...
        numel(y_cal), numel(y_op), numel(y_te));

    % ---------------- BMA: calibration / operational / testing ------------
    fprintf('\ncomputing BMA calibration (n=%d)...\n', numel(y_cal));
    bmaCal = finish_common(output,D_cal,y_cal,options);
    fprintf('computing BMA operational (n=%d)...\n', numel(y_op));
    bmaOp = eval_bma(method,D_op,y_op,options,a,b,output);
    fprintf('computing BMA testing (n=%d)...\n', numel(y_te));
    bmaTe = eval_bma(method,D_te,y_te,options,a,b,output);

    % ---------------- DBMA lambda search on operational period ------------
    lams = 0.1:0.1:0.9;
    fprintf('\nDBMA lambda search on operational period...\n');
    search = zeros(numel(lams),4);       % [lambda loglik mQS mCRPS]
    for j = 1:numel(lams)
        vj = MOD_DBMA2_line(D_op,y_op,options,a,b,output,lams(j));
        search(j,:) = [lams(j) vj.loglik vj.mQS vj.mCRPS];
    end
    [~,iOpt] = max(search(:,2));         % Eq.(13): maximize loglik
    lamStar = search(iOpt,1);
    fprintf('lambda* = %.2f (loglik=%.4f)\n', lamStar, search(iOpt,2));

    % ---------------- DBMA with one fixed lambda for all periods ----------
    fprintf('computing DBMA calibration (lambda=%.2f)...\n', lamStar);
    dbmaCal = eval_dbma(D_cal,y_cal,options,a,b,output,lamStar);
    fprintf('computing DBMA operational (lambda=%.2f)...\n', lamStar);
    dbmaOp = eval_dbma(D_op,y_op,options,a,b,output,lamStar);
    fprintf('computing DBMA testing (lambda=%.2f)...\n', lamStar);
    dbmaTe = eval_dbma(D_te,y_te,options,a,b,output,lamStar);

    % ---------------- save raw results ------------------------------------
    save(fullfile(LEAFDIR,['bma_results_' tg '.mat']), ...
        'bmaCal','bmaOp','bmaTe','output','options');
    save(fullfile(LEAFDIR,['dbma_results_' tg '.mat']), ...
        'dbmaCal','dbmaOp','dbmaTe','lamStar','search','options');

    % ---------------- six-row summary -------------------------------------
    res   = {bmaCal,dbmaCal,bmaOp,dbmaOp,bmaTe,dbmaTe};
    rowNames = {'BMA_cal','DBMA_cal','BMA_op','DBMA_op','BMA_te','DBMA_te'};
    T = zeros(6,numel(flds));
    for j = 1:6
        T(j,:) = metrics(res{j},flds);
    end
    tbl = array2table(T,'RowNames',rowNames,'VariableNames',flds);
    writetable(tbl, fullfile(LEAFDIR,['results_summary_' tg '.csv']), ...
        'WriteRowNames',true);

    searchTbl = array2table(search,'VariableNames',{'lambda','loglik','mQS','mCRPS'});
    writetable(searchTbl, fullfile(LEAFDIR,['lambda_search_' tg '.csv']));

    % side-by-side comparison, metric by metric
    cmpTbl = array2table(T','VariableNames',rowNames);
    cmpTbl = addvars(cmpTbl,flds(:),'Before',1,'NewVariableNames','metric');
    cmpTbl.Delta_cal = (T(2,:) - T(1,:))';
    cmpTbl.Delta_op  = (T(4,:) - T(3,:))';
    cmpTbl.Delta_te  = (T(6,:) - T(5,:))';
    writetable(cmpTbl, fullfile(LEAFDIR,['period_comparison_' tg '.csv']));

    % flds index: RMSE=10, R2=11, CRC=14
    fprintf('\n%-10s %10s %10s %10s %10s %10s %10s\n', ...
        'period','BMA_R2','DBMA_R2','BMA_RMSE','DBMA_RMSE','BMA_CRC','DBMA_CRC');
    fprintf('%-10s %10.4f %10.4f %10.2f %10.2f %10.4f %10.4f\n', ...
        'cal',  T(1,11),T(2,11),T(1,10),T(2,10),T(1,14),T(2,14));
    fprintf('%-10s %10.4f %10.4f %10.2f %10.2f %10.4f %10.4f\n', ...
        'operational',T(3,11),T(4,11),T(3,10),T(4,10),T(3,14),T(4,14));
    fprintf('%-10s %10.4f %10.4f %10.2f %10.2f %10.4f %10.4f\n', ...
        'testing', T(5,11),T(6,11),T(5,10),T(6,10),T(5,14),T(6,14));
    fprintf('\nSAVED BMA/DBMA results + tables for %s\n', tg);
end
fprintf('\ndone %s\n', datestr(now));
end

% ------------------------------------------------------------------------- %
function val = eval_bma(method,D,y,options,a,b,output)
% Leaf evaluator: bias correction (a,b) is applied INSIDE this function.
[val,~] = MODELAVG_eval_line(method,D,y,options,a,b,output);
% alpha1/HH are added numerically by the local helper (no figures).
val = add_alpha1_hh(val,y);
val = finish_common(val,D,y,options);
end

function val = eval_dbma(D,y,options,a,b,output,lam)
% Leaf DBMA: MOD_DBMA2_line applies bias correction; MOD_DBMA2 does not.
val = MOD_DBMA2_line(D,y,options,a,b,output,lam);
% alpha1/HH are added numerically by the local helper (no figures).
val = add_alpha1_hh(val,y);
val = finish_common(val,D,y,options);
end

function val = add_alpha1_hh(val,y)
% Reproduces the numeric part of postplot_wjb1 / postplot_DBMA (lines 110-115)
% without any figure call: PER2=cdf_Y, PER1=RankP(y), alpha1 from the
% empirical-vs-uniform PIT difference, HH from the Kolmogorov-Smirnov test.
PER2 = val.cdf_Y;
PER1 = RankP(y);
PPA  = sort(PER1);  PPB = sort(PER2);
val.alpha1 = 1 - 2*sum(abs(PPA-PPB))/numel(PPA);
[HH,~] = kstest(PPB,[PPB,unifcdf(PPB)],0.05);
val.HH = HH(1,1);
end

function val = finish_common(val,D,y,options) %#ok<INUSD>
% CRC and DI, identical convention to compute_bma_dbma_wjb.
% NOTE: leaf cal files store coverage as [1 x 2*na] (first na = the real
% coverages, last na = zeros left by leaf_postproc_noflag), whereas WJB
% stores [1 x na].  Keep only the first numel(XX) entries so the CRC
% dimension matches; this does not change the CRC value.
XX = ([0.95:-0.05:0.05]*100)';
SBC = val.coverage(:);
if numel(SBC) > numel(XX), SBC = SBC(1:numel(XX)); end
val.CRC = 1 - sum((SBC-XX).^2)/sum((XX-mean(XX)).^2);
[~,ls2] = size(val.pred);
kk1 = 1; kk2 = ls2; die = zeros(ls2/2,1);
for i = 1:(ls2/2)
    pair = abs(val.pred(:,kk2)-val.pred(:,kk1))./y;
    die(i) = mean(pair,'omitnan');
    kk1 = kk1+1; kk2 = kk2-1;
end
val.DI = mean(die);
end

function v = metrics(val,flds)
% Leaf metric row: 17 columns, no annual NSE/REP/REV/ET (no year column).
v = zeros(1,numel(flds));
for i = 1:numel(flds)
    n = flds{i};
    switch n
        case 'coverage1'
            x = val.coverage(1)/100;
        case 'spread1'
            x = val.spread(1);
        otherwise
            if isfield(val,n), x = val.(n); else, x = NaN; end
    end
    if isempty(x), x = NaN; end
    v(i) = x(1);
end
end

function compute_bma_dbma_wjb()
% COMPUTE_BMA_DBMA_WJB  BMA/DBMA evaluation for the WJB seed-7123 cal file.
%
%   compute_bma_dbma_wjb()
%
% Reads <HERE>/wjb/cal_T12000_gnormal_V4_s7123.mat and evaluates BMA and
% DBMA on the calibration, operational and testing periods.  The DBMA
% lambda is searched only on the operational period by maximizing loglik;
% the same fixed lambda is then used for all three periods.
%
% PORTABLE: paths are derived from this file via mfilename.
%   HERE    = <this file's folder>            (Modules and Data3/DBMA)
%   MODULES = parent of HERE                  (Modules and Data3)
%   WJBDIR  = <HERE>/wjb
%
% OUTPUT (into <WJBDIR>):
%   bma_results_wjb_s7123.mat
%   dbma_results_wjb_s7123.mat
%   results_summary_wjb_s7123.csv
%   lambda_search_wjb_s7123.csv
%   period_comparison_wjb_s7123.csv

% ---------------- relative paths ----------------
HERE    = fileparts(mfilename('fullpath'));
MODULES = fileparts(HERE);
WJBDIR  = fullfile(HERE,'wjb');

addpath(genpath(MODULES));
set(groot,'DefaultFigureVisible','off');

fprintf('\n============================================================\n');
fprintf('compute_bma_dbma_wjb  %s\n', datestr(now));
fprintf('HERE    = %s\n', HERE);
fprintf('WJBDIR  = %s\n', WJBDIR);
fprintf('============================================================\n');

% ---------------- load cal ----------------
calFile = fullfile(WJBDIR,'cal_T12000_gnormal_V4_s7123.mat');
if ~exist(calFile,'file')
    error('compute_bma_dbma_wjb:missingCal','cal file not found: %s',calFile);
end
r = load(calFile);
if isfield(r,'output')
    output = r.output;
elseif isfield(r,'outF')
    output = r.outF;
else
    error('compute_bma_dbma_wjb:badCal','cal has neither .output nor .outF');
end
if isfield(r,'method')
    method = r.method;
else
    method = 'bma';
end
if isfield(r,'options')
    options = r.options;
else
    options.PDF      = 'gen_normal';
    options.VAR      = '4';
    options.TAU      = '2';
    options.alpha    = [0.05:0.05:0.95];
    options.print    = 'no';
    options.postproc = 'yes';
end
options.print    = 'no';
options.postproc = 'yes';
if isfield(r,'S')
    S = r.S;
else
    S = load(fullfile(HERE,'dataQwjb.txt'));
end

idx_cal  = 1:5479;
idx_eval = 5480:7670;
if isfield(r,'idx_cal') && ~isempty(r.idx_cal)
    idx_cal = r.idx_cal(:)';
end
YYcal = S(idx_cal,11);
YYeva = S(idx_eval,11);
isOp  = YYeva < 2008;
isTe  = YYeva >= 2008;

D_cal = S(idx_cal,1:9);  y_cal = S(idx_cal,10);
D_op  = S(idx_eval(isOp),1:9);  y_op = S(idx_eval(isOp),10);
D_te  = S(idx_eval(isTe),1:9);  y_te = S(idx_eval(isTe),10);
a = zeros(1,9); b = ones(1,9);   % no bias correction (WJB)

fprintf('cal file : %s\n', calFile);
fprintf('baseline ML size=%s, loglik(cal)=%.6f\n', ...
    mat2str(size(output.ML)), output.loglik);
if isfield(r,'meta') && isfield(r.meta,'window')
    fprintf('cal MAP window = %s\n', r.meta.window);
end
fprintf('n(cal)=%d  n(op)=%d  n(te)=%d\n', ...
    numel(y_cal), numel(y_op), numel(y_te));

flds = {'mQS','mLS','mSS','mCRPS','mES','mRLBL_anal','mCv_anal', ...
        'coverage1','spread1','loglik','RMSE','R2','KGE', ...
        'NSE','REP','REV','ET','CRC','DI','HH','alpha1', ...
        'REP_abs','REV_abs','ET_abs'};

% ---------------- BMA: calibration / operational / testing ----------------
fprintf('\ncomputing BMA calibration (n=%d)...\n', numel(y_cal));
bmaCal = finish_common(output,D_cal,y_cal,options);
fprintf('computing BMA operational (n=%d)...\n', numel(y_op));
bmaOp = eval_bma(method,D_op,y_op,options,a,b,output);
fprintf('computing BMA testing (n=%d)...\n', numel(y_te));
bmaTe = eval_bma(method,D_te,y_te,options,a,b,output);

% ---------------- DBMA lambda search on operational period ----------------
lams = 0.1:0.1:0.9;
fprintf('\nDBMA lambda search on operational period...\n');
search = zeros(numel(lams),4);      % [lambda loglik mQS mCRPS]
for j = 1:numel(lams)
    vj = MOD_DBMA2(D_op,y_op,options,a,b,output,lams(j));
    search(j,:) = [lams(j) vj.loglik vj.mQS vj.mCRPS];
end
[~,best] = max(search(:,2));        % Eq.(13): maximize loglik
lamStar = search(best,1);
fprintf('lambda* = %.2f (loglik=%.4f)\n', lamStar, search(best,2));

% ---------------- DBMA with one fixed lambda for all periods ----------------
fprintf('computing DBMA calibration (lambda=%.2f)...\n', lamStar);
dbmaCal = eval_dbma(D_cal,y_cal,options,a,b,output,lamStar);
fprintf('computing DBMA operational (lambda=%.2f)...\n', lamStar);
dbmaOp = eval_dbma(D_op,y_op,options,a,b,output,lamStar);
fprintf('computing DBMA testing (lambda=%.2f)...\n', lamStar);
dbmaTe = eval_dbma(D_te,y_te,options,a,b,output,lamStar);

% ---------------- save raw results ----------------
save(fullfile(WJBDIR,'bma_results_wjb_s7123.mat'), ...
    'bmaCal','bmaOp','bmaTe','output','options');
save(fullfile(WJBDIR,'dbma_results_wjb_s7123.mat'), ...
    'dbmaCal','dbmaOp','dbmaTe','lamStar','search','options');

% ---------------- six-row summary ----------------
res   = {bmaCal,dbmaCal,bmaOp,dbmaOp,bmaTe,dbmaTe};
idx   = {idx_cal,idx_cal,idx_eval,idx_eval,idx_eval,idx_eval};
masks = {true(numel(idx_cal),1),true(numel(idx_cal),1), ...
         isOp(:),isOp(:),isTe(:),isTe(:)};
rowNames = {'BMA_cal','DBMA_cal','BMA_op','DBMA_op','BMA_te','DBMA_te'};
T = zeros(6,numel(flds));
for j = 1:6
    T(j,:) = metrics(res{j},S,idx{j},masks{j});
end
tbl = array2table(T,'RowNames',rowNames,'VariableNames',flds);
writetable(tbl, fullfile(WJBDIR,'results_summary_wjb_s7123.csv'), ...
    'WriteRowNames',true);

searchTbl = array2table(search,'VariableNames',{'lambda','loglik','mQS','mCRPS'});
writetable(searchTbl, fullfile(WJBDIR,'lambda_search_wjb_s7123.csv'));

% side-by-side comparison, metric by metric
cmpTbl = array2table(T','VariableNames',rowNames);
cmpTbl = addvars(cmpTbl,flds(:),'Before',1,'NewVariableNames','metric');
cmpTbl.Delta_cal = (T(2,:) - T(1,:))';
cmpTbl.Delta_op  = (T(4,:) - T(3,:))';
cmpTbl.Delta_te  = (T(6,:) - T(5,:))';
writetable(cmpTbl, fullfile(WJBDIR,'period_comparison_wjb_s7123.csv'));

fprintf('\n%-10s %12s %12s %12s %12s %12s %12s\n', ...
    'period','BMA_NSE','DBMA_NSE','BMA_RMSE','DBMA_RMSE','BMA_CRC','DBMA_CRC');
fprintf('%-10s %12.4f %12.4f %12.2f %12.2f %12.4f %12.4f\n', ...
    'cal',  T(1,14),T(2,14),T(1,11),T(2,11),T(1,18),T(2,18));
fprintf('%-10s %12.4f %12.4f %12.2f %12.2f %12.4f %12.4f\n', ...
    'operational',T(3,14),T(4,14),T(3,11),T(4,11),T(3,18),T(4,18));
fprintf('%-10s %12.4f %12.4f %12.2f %12.2f %12.4f %12.4f\n', ...
    'testing', T(5,14),T(6,14),T(5,11),T(6,11),T(5,18),T(6,18));
fprintf('\nSAVED BMA/DBMA results, six-period summary and comparison tables.\n');
fprintf('done %s\n', datestr(now));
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
XX = ([0.95:-0.05:0.05]*100)';
SBC = val.coverage(:);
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

function v = metrics(val,S,idx,periodMask)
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
idx = idx(:);
periodMask = periodMask(:);
YY = S(idx,11);
yy = unique(YY(periodMask));
nse = zeros(numel(yy),1); ef = nse; ev = nse; et = nse;
kgeY = zeros(numel(yy),1);
yAll = S(idx,10);
ye = val.Ye(:);
for q = 1:numel(yy)
    fullMask = periodMask & (YY==yy(q));
    localMask = fullMask(periodMask);
    yyv = yAll(fullMask);
    pred = ye(localMask);
    [nse(q),ef(q),ev(q),et(q)] = ErrAna1(yyv,pred,sum(localMask));
    % KGE is likewise a mean of yearly KGE values (same convention as NSE)
    mo=mean(yyv); ms=mean(pred); so=std(yyv); ss=std(pred);
    r=(mean(pred.*yyv)-ms*mo)/(ss*so);
    kgeY(q)=1-sqrt((r-1)^2+(ms/mo-1)^2+(ss/so-1)^2);
end
v(13) = mean(kgeY);   % KGE: yearly average (overrides whole-period compKGE)
v(14) = mean(nse); v(15) = mean(ef); v(16) = mean(ev); v(17) = mean(et);
v(22) = mean(abs(ef)); v(23) = mean(abs(ev)); v(24) = mean(abs(et));
end

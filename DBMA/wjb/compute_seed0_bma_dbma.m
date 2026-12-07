function compute_seed0_bma_dbma(seed)
% Compute full BMA and DBMA evaluation results for one GN V4 calibration
% run (T = d*12000). The seed is a four-digit integer drawn at random;
% pass the seed of an existing cal file to reproduce that run.
%
%   compute_seed0_bma_dbma(SEED)   % e.g. compute_seed0_bma_dbma(8422)
%   compute_seed0_bma_dbma()       % draw a new four-digit seed
%
% The cal file must be produced first by run_gnV4_newseed(SEED).
% Outputs are written next to this script.

HERE    = fileparts(mfilename('fullpath'));   % <...>/DBMA/wjb
DBMA    = fileparts(HERE);                    % <...>/DBMA
MODULES = fileparts(DBMA);                    % <...>/Modules and Data3
addpath(genpath(DBMA)); addpath(MODULES);
set(groot,'DefaultFigureVisible','off');

if nargin < 1 || isempty(seed)
    seed = randi([1000,9999]);                % random four-digit seed
end
seed = double(seed);
outdir = HERE;
if ~exist(outdir,'dir'), mkdir(outdir); end

% ---- locate cal file produced by run_gnV4_newseed ----------------------
name = sprintf('cal_T12000_gnormal_V4_s%d.mat',seed);
calFile = fullfile(outdir,name);
if ~exist(calFile,'file')
    error('cal file not found: %s  (run run_gnV4_newseed(%d) first)', calFile, seed);
end
r = load(calFile);
output = r.output;                    % .ML (1x27), loglik, etc.
method = r.method;
options = r.options;                  % gen_normal / VAR4 / TAU2, alpha grid
S = r.S;
idx_eval = 5480:7670;
a = zeros(1,9); b = ones(1,9);        % no bias correction (WJB)

YYeva = S(idx_eval,11);
isOp = YYeva < 2008;
isTe = YYeva >= 2008;

fprintf('\n=== GN V4 run seed=%d (T=d*12000) ===\n',seed);
fprintf('baseline ML size=%s, loglik(cal)=%.4f\n',mat2str(size(output.ML)),output.loglik);

% ================= BMA on both periods =================
D_op = S(idx_eval(isOp),1:9); y_op = S(idx_eval(isOp),10);
D_te = S(idx_eval(isTe),1:9); y_te = S(idx_eval(isTe),10);

fprintf('computing BMA operational (n=%d)...\n',numel(y_op));
bmaOp = eval_bma(method,D_op,y_op,options,a,b,output);
fprintf('computing BMA testing (n=%d)...\n',numel(y_te));
bmaTe = eval_bma(method,D_te,y_te,options,a,b,output);

% ================= DBMA lambda search on operational period =================
lams = 0.1:0.1:0.9;
fprintf('DBMA lambda search on operational period...\n');
search = zeros(numel(lams),4);        % [lambda loglik mQS mCRPS]
for j = 1:numel(lams)
    vj = MOD_DBMA2(D_op,y_op,options,a,b,output,lams(j));
    search(j,:) = [lams(j) vj.loglik vj.mQS vj.mCRPS];
end
[~,iOpt] = max(search(:,2));          % maximize loglik
lamStar = search(iOpt,1);
fprintf('lambda* = %.2f (loglik=%.4f)\n',lamStar,search(iOpt,2));

% ================= DBMA on both periods with lambda* =================
fprintf('computing DBMA operational (lambda=%.2f)...\n',lamStar);
dbmaOp = eval_dbma(D_op,y_op,options,a,b,output,lamStar);
fprintf('computing DBMA testing (lambda=%.2f)...\n',lamStar);
dbmaTe = eval_dbma(D_te,y_te,options,a,b,output,lamStar);

% ================= save raw result structures FIRST =================
save(fullfile(outdir,sprintf('bma_results_s%d.mat',seed)),'bmaOp','bmaTe','options');
save(fullfile(outdir,sprintf('dbma_results_s%d.mat',seed)),'dbmaOp','dbmaTe','lamStar','search','options');
fprintf('RAW SAVED for seed %d\n',seed);

% ================= build summary table =================
flds = {'mQS','mLS','mSS','mCRPS','mES','mRLBL_anal','mCv_anal', ...
        'coverage1','spread1','loglik','RMSE','R2','KGE', ...
        'NSE','REP','REV','ET','CRC','DI','HH','alpha1'};
res = {bmaOp, bmaTe, dbmaOp, dbmaTe};
T = zeros(4,numel(flds));
for k = 1:4
    v = pack(res{k});
    fprintf('  row%d pack len=%d (expected %d)\n',k,numel(v),numel(flds));
    T(k,:) = v;
end
rows = {'BMA_op','BMA_te','DBMA_op','DBMA_te'};
tbl = array2table(T,'RowNames',rows,'VariableNames',flds);
writetable(tbl,fullfile(outdir,sprintf('results_summary_s%d.csv',seed)),'WriteRowNames',true);
searchTbl = array2table(search,'VariableNames',{'lambda','loglik','mQS','mCRPS'});
writetable(searchTbl,fullfile(outdir,sprintf('lambda_search_s%d.csv',seed)));
fprintf('SAVED bma_results / dbma_results / results_summary / lambda_search for seed %d\n',seed);
end

function val = eval_bma(method,D,y,options,a,b,output)
[val,~] = MODELAVG_eval(method,D,y,options,a,b,output);
val = postplot_wjb1(method,D,y,options,val);
val = finish(val,D,y,options);
end

function val = eval_dbma(D,y,options,a,b,output,lam)
val = MOD_DBMA2(D,y,options,a,b,output,lam);
val = postplot_DBMA(D,y,options,val);
val = finish(val,D,y,options);
end

function val = finish(val,D,y,options)
[~,ls2] = size(val.pred);
XX = [0.95:-0.05:0.05]*100;
SBC = val.coverage';
val.CRC = 1 - sum((SBC-XX).^2)/sum((XX-mean(XX)).^2);
DIE = zeros(ls2/2,1);
kk1 = 1; kk2 = ls2;
for i = 1:(ls2/2)
    pair = abs(val.pred(:,kk2)-val.pred(:,kk1))./y;
    DIE(i) = mean(pair,'omitnan');
    kk1 = kk1+1; kk2 = kk2-1;
end
val.DI = mean(DIE);
[NSE,REP,REV,ET] = ErrAna1(y,val.Ye,numel(y));
val.NSE = NSE; val.REP = REP; val.REV = REV; val.ET = ET;
end

function v = pack(val)
names = {'mQS','mLS','mSS','mCRPS','mES','mRLBL_anal','mCv_anal', ...
         'coverage','spread','loglik','RMSE','R2','KGE', ...
         'NSE','REP','REV','ET','CRC','DI','HH','alpha1'};
v = zeros(1,numel(names));
for i = 1:numel(names)
    n = names{i};
    if strcmp(n,'coverage'), x = val.coverage(1)/100;
    elseif strcmp(n,'spread'), x = val.spread(1);
    elseif isfield(val,n), x = val.(n);
    else, x = NaN;
    end
    if isempty(x), x = NaN; end
    v(i) = x(1);   % force scalar
end
end

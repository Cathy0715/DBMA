function compute_paper_tables()
% COMPUTE_PAPER_TABLES  Recompute every value used in paper Tables 1-6.
%
%   compute_paper_tables()
%
% This script writes the final formatted workbook
%   <DBMA>/wjb/paper tables.xlsx
%
% All paths are derived from this file (portable). No log files or CSV
% results are written inside Modules and Data3.
%
% Table 1 : 12 marginal-distribution configurations (6 shapes x Single/Group).
%           QS/LS/SS come from output.mQS/mLS/mSS stored in the 12 cal files;
%           loglik is the MAP90 value listed in results/loglik_map_check.csv
%           (identical to the loglik column of results.xlsx).
% Table 2 : DBMA lambda search on the operational period. QS/LS/SS/loglik/
%           mCRPS are recomputed with MOD_DBMA2 for lambda = 0.1 ... 0.9.
% Table 3 : BMA fixed weights (ML) and DBMA op/te time-averaged weights.
% Table 4 : Deterministic metrics. Single models are recomputed from the nine
%           member forecasts; BMA/DBMA columns are recomputed from saved Ye.
%           Definitions (yearly-averaged NSE/REP/REV, whole-period KGE) are
%           exactly those used by compute_bma_dbma_wjb.m.
% Table 5 : RMSE by observed-flow quartile, computed from saved Ye.
% Table 6 : Probabilistic scores from results_summary_wjb_s7123.csv.

warning('off', 'all');
HERE    = fileparts(mfilename('fullpath'));
MODULES = fileparts(HERE);
WJBDIR  = fullfile(HERE, 'wjb');
MDA_DIR = fullfile(WJBDIR, 'Marg Dis Ana');
addpath(genpath(MODULES));

fprintf('\n===== compute_paper_tables  %s =====\n', datestr(now));

%% ============================== Table 1 =================================
shapeOrder = {'normal','lognormal','gnormal','tnormal','gamma','gev'};
shapeLabel = {'Normal','Lognormal','Generalized normal','Truncated normal', ...
              'Gamma','Generalized extreme value'};
chkC = readcell(fullfile(MDA_DIR,'results','loglik_map_check.csv'),'Delimiter',',');
colFile = find(strcmp(chkC(1,:),'file'),1);
colLL   = find(strcmp(chkC(1,:),'loglik_MAP90'),1);
if isempty(colFile) || isempty(colLL)
    error('Table1: loglik_map_check.csv header not recognized');
end

order = 0;
t1shape = cell(12,1); t1var = zeros(12,1); t1seed = cell(12,1);
t1qs = zeros(12,1); t1ls = zeros(12,1); t1ss = zeros(12,1); t1ll = zeros(12,1);
for s = 1:numel(shapeOrder)
    for v = [3 4]
        fn = sprintf('cal_T12000_%s_V%d_', shapeOrder{s}, v);
        dd = dir(fullfile(MDA_DIR,'chains',[fn '*.mat']));
        if numel(dd) ~= 1
            error('Table1: expected exactly one file for %s, found %d', fn, numel(dd));
        end
        base = dd(1).name;
        C = load(fullfile(MDA_DIR,'chains',base),'output');
        o = C.output;
        baseCsv = strrep(base, 'cal_', 'chain_');
        k = find(strcmp(chkC(2:end,colFile), baseCsv), 1);
        if isempty(k)
            error('Table1: %s not found in loglik_map_check.csv', base);
        end
        order = order + 1;
        t1shape{order} = shapeLabel{s};
        t1var(order)   = v;
        tok = regexp(base,'_s(\d+)\.mat$','tokens','once');
        t1seed{order}  = tok{1};
        t1qs(order) = o.mQS;
        t1ls(order) = o.mLS;
        t1ss(order) = o.mSS;
        t1ll(order) = chkC{1+k, colLL};
    end
end
varLabel = cell(12,1);
for k = 1:12
    varLabel{k} = 'Single';
    if t1var(k) == 4, varLabel{k} = 'Group'; end
end
T1 = table((1:12)', t1shape, varLabel, t1seed, t1qs, t1ls, t1ss, t1ll, ...
    'VariableNames', {'order','shape','variance','seed','QS','LS','SS','loglik'});

%% ============================== Table 2 =================================
calFile = fullfile(WJBDIR,'cal_T12000_gnormal_V4_s7123.mat');
r = load(calFile);
output = r.output;
options = r.options;
options.print = 'no';
options.postproc = 'yes';
if isfield(r,'S'), S = r.S; else, S = load(fullfile(HERE,'dataQwjb.txt')); end
idx_cal  = 1:5479;
idx_eval = 5480:7670;
if isfield(r,'idx_cal') && ~isempty(r.idx_cal), idx_cal = r.idx_cal(:)'; end
YYeva = S(idx_eval,11);
isOp  = YYeva < 2008;
D_op  = S(idx_eval(isOp),1:9);
y_op  = S(idx_eval(isOp),10);
a = zeros(1,9); b = ones(1,9);

lams = (0.1:0.1:0.9)';
t2qs = zeros(9,1); t2ls = zeros(9,1); t2ss = zeros(9,1);
t2ll = zeros(9,1); t2crps = zeros(9,1);
for j = 1:numel(lams)
    evalc('vj = MOD_DBMA2(D_op, y_op, options, a, b, output, lams(j));');
    t2ll(j)   = vj.loglik;
    t2qs(j)   = vj.mQS;
    t2ls(j)   = vj.mLS;
    t2ss(j)   = vj.mSS;
    t2crps(j) = vj.mCRPS;
    fprintf('  lambda %.1f  loglik %.3f  QS %.6f  LS %.6f  SS %.6f  CRPS %.6f\n', ...
        lams(j), t2ll(j), t2qs(j), t2ls(j), t2ss(j), t2crps(j));
end
[~,best] = max(t2ll);
lamStar = lams(best);
T2 = table(lams, t2qs, t2ls, t2ss, t2ll, t2crps, ...
    'VariableNames', {'lambda','QS','LS','SS','loglik','mCRPS'});
fprintf('  lambda* = %.2f\n', lamStar);

%% ============================== Table 3 =================================
bm  = load(fullfile(WJBDIR,'bma_results_wjb_s7123.mat'));
dbm = load(fullfile(WJBDIR,'dbma_results_wjb_s7123.mat'));
models = {'XAJ','GR4J','HYMOD','M1','M2','M3','M4','M5','M6'}';
T3 = table(models, bm.output.ML(1:9)', mean(dbm.dbmaOp.opt,1)', mean(dbm.dbmaTe.opt,1)', ...
    'VariableNames', {'model','BMA_fixed','DBMA_op_mean','DBMA_te_mean'});

%% ============================== Table 4 =================================
% Reload explicitly so that Table 4-6 never depend on workspace changes made
% during the lambda search.
bm  = load(fullfile(WJBDIR,'bma_results_wjb_s7123.mat'));
dbm = load(fullfile(WJBDIR,'dbma_results_wjb_s7123.mat'));
YY = S(idx_eval,11);
y  = S(idx_eval,10);
D  = S(idx_eval,1:9);
isOp4 = YY < 2008;
isTe4 = YY >= 2008;

modelSet4 = {D(isOp4,:), bm.bmaOp.Ye(:), dbm.dbmaOp.Ye(:), ...
             D(isTe4,:), bm.bmaTe.Ye(:), dbm.dbmaTe.Ye(:)};
period4   = {'Operational','Operational','Operational','Testing','Testing','Testing'};
setName4  = {'M','BMA','DBMA','M','BMA','DBMA'};

rows = cell(22,5);
ii = 0;
for k = 1:numel(modelSet4)
    P = modelSet4{k};
    msk = isOp4;
    if k > 3, msk = isTe4; end
    yrs = unique(YY(msk));
    if size(P,2) == 9
        for m = 1:9
            [nse, ef, ev] = det_metrics(y(msk), P(:,m), YY(msk), yrs);
            ii = ii + 1;
            rows(ii,:) = {period4{k}, models{m}, nse, ef, ev};
        end
    else
        [nse, ef, ev] = det_metrics(y(msk), P(:), YY(msk), yrs);
        ii = ii + 1;
        rows(ii,:) = {period4{k}, setName4{k}, nse, ef, ev};
    end
end
% KGE, like NSE / REP_abs / REV_abs, is the mean of the yearly values:
% each year gets its own KGE (r / alpha / beta from that year only), then
% the yearly values are averaged (compKGE_annual).
T4det = cell2table(rows(1:ii,:), 'VariableNames', ...
        {'period','model','NSE','REP_abs','REV_abs'});
kge = zeros(ii,1);
predByName = {bm.bmaOp.Ye(:), dbm.dbmaOp.Ye(:), bm.bmaTe.Ye(:), dbm.dbmaTe.Ye(:)};
for k = 1:ii
    isOpRow = strcmp(T4det.period{k},'Operational');
    mdl = T4det.model{k};
    switch mdl
        case 'BMA'
            pp = predByName{1 + 2*~isOpRow};
        case 'DBMA'
            pp = predByName{2 + 2*~isOpRow};
        otherwise
            mdlIdx = find(strcmp(models, mdl),1);
            if isOpRow, pp = D(isOp4,mdlIdx); else, pp = D(isTe4,mdlIdx); end
    end
    if isOpRow, yy = y(isOp4); yrRow = YY(isOp4); else, yy = y(isTe4); yrRow = YY(isTe4); end
    kge(k) = compKGE_annual(yy(:), pp(:), yrRow(:));
end
T4det.KGE = kge;
T4det = T4det(:,[1 2 3 6 4 5]);

%% ============================== Table 5 =================================
pred5 = {bm.bmaOp.Ye(:), dbm.dbmaOp.Ye(:), bm.bmaTe.Ye(:), dbm.dbmaTe.Ye(:)};
msk5  = {isOp4, isOp4, isTe4, isTe4};
lab5  = {'0~25%','25%~50%','50%~75%','75%~100%'}';
rmse5 = zeros(4,4);
for j = 1:4
    for k = 1:4
        yy = y(msk5{k});
        yy = yy(:);
        pp = pred5{k};
        q  = quantile(yy, [0.25 0.5 0.75]);
        e  = [0 q max(yy)];
        idx = yy > e(j) & yy <= e(j+1);
        rmse5(j,k) = sqrt(mean((pp(idx)-yy(idx)).^2));
    end
end
T5 = array2table(rmse5, 'VariableNames', ...
     {'BMA_op','DBMA_op','BMA_te','DBMA_te'});
T5 = addvars(T5, lab5, 'Before',1, 'NewVariableNames','flowRange');

%% ============================== Table 6 =================================
summ = readtable(fullfile(WJBDIR,'results_summary_wjb_s7123.csv'), ...
                 'Delimiter',',','VariableNamingRule','preserve');
f6 = {'mRLBL_anal','mQS','mLS','mSS','mCRPS','CRC'};
metric6 = {'R','QS','LS','SS','CRPS','CRC'}';
v6 = zeros(6,4);
cols = {'BMA_op','DBMA_op','BMA_te','DBMA_te'};
for k = 1:4
    rowIdx = find(strcmp(summ{:,1}, cols{k}), 1);
    if isempty(rowIdx), error('Table6: missing row %s', cols{k}); end
    for m = 1:6
        v6(m,k) = summ{rowIdx, f6{m}};
    end
end
T6 = array2table(v6, 'VariableNames', cols);
T6 = addvars(T6, metric6, 'Before',1, 'NewVariableNames','metric');

%% ==================== formatted Excel workbook ==========================
xlsxFile = fullfile(WJBDIR, 'paper tables.xlsx');
write_paper_tables_xlsx(xlsxFile, T1, T2, T3, T4det, T5, T6);
fprintf('Formatted workbook -> %s\n', xlsxFile);
fprintf('===== DONE =====\n');
end

% -------------------------------------------------------------------------
function [nse, repAbs, revAbs] = det_metrics(obs, pred, yearVec, years)
nse = zeros(numel(years),1);
ef  = nse; ev = nse;
for q = 1:numel(years)
    fm = yearVec == years(q);
    [nse(q), ef(q), ev(q)] = ErrAna1(obs(fm), pred(fm), sum(fm));
end
nse = mean(nse);
repAbs = mean(abs(ef));
revAbs = mean(abs(ev));
end

% -------------------------------------------------------------------------
function write_paper_tables_xlsx(xlsxFile, T1, T2, T3, T4det, T5, T6)
%WRITE_PAPER_TABLES_XLSX Write Tables 1-6 with the paper's layout.
%
%   One worksheet per table, named "Table 1" ... "Table 6". The workbook is
%   built through MATLAB's Excel COM interface so that multi-level headers
%   and the paper's horizontal rules can be reproduced exactly.

if exist(xlsxFile, 'file')
    delete(xlsxFile);
end

Excel = actxserver('Excel.Application');
try
    Excel.Visible = false;
    Excel.DisplayAlerts = false;
    Excel.ScreenUpdating = false;

    wb = Excel.Workbooks.Add();
    while wb.Worksheets.Count > 1
        wb.Worksheets.Item(wb.Worksheets.Count).Delete();
    end
    for k = 1:6
        if k == 1
            sh = wb.Worksheets.Item(1);
        else
            sh = wb.Worksheets.Add([], wb.Worksheets.Item(k-1));
        end
        sh.Name = sprintf('Table %d', k);
    end

    write_table1(wb.Worksheets.Item('Table 1'), T1);
    write_table2(wb.Worksheets.Item('Table 2'), T2);
    write_table3(wb.Worksheets.Item('Table 3'), T3);
    write_table4(wb.Worksheets.Item('Table 4'), T4det);
    write_table5(wb.Worksheets.Item('Table 5'), T5);
    write_table6(wb.Worksheets.Item('Table 6'), T6);

    wb.SaveAs(xlsxFile, 51);   % 51 = xlOpenXMLWorkbook
    wb.Close(false);
    Excel.Quit();
    delete(Excel);
catch ME
    try, wb.Close(false); catch, end %#ok<TRYNC>
    try, Excel.Quit(); catch, end %#ok<TRYNC>
    try, delete(Excel); catch, end %#ok<TRYNC>
    rethrow(ME);
end
end

% -------------------------------------------------------------------------
function write_table1(sh, T1)
titleTxt = 'Table 1 Scoring Metrics for Marginal Distribution';
apply_base_style(sh, 'A1:M1', 'A1:M7');
sh.Range('A1').Value = titleTxt;

dists = {'Normal', 'Lognormal', 'Generalized normal', 'Truncated normal', ...
         'Gamma', ['Generalized' char(10) 'extreme value']};
hdr = cell(2,13);
for k = 1:6
    hdr{1,2*k}   = dists{k};
    hdr{1,2*k+1} = dists{k};
end
hdr(2,2:13) = {'Single','Group','Single','Group','Single','Group', ...
               'Single','Group','Single','Group','Single','Group'};
sh.Range('A2:M3').Value = hdr;

m = [T1.QS T1.LS T1.SS T1.loglik].';
body = cell(4,13);
body(:,1) = {'QS'; 'LS'; 'SS'; ['BMA' char(10) 'log-likelihood']};
for k = 1:12
    for r = 1:3
        body{r,k+1} = m(r,k);
    end
    body{4,k+1} = m(4,k);
end
sh.Range('A4:M7').Value = body;

for k = 1:6
    sh.Range([colchar(2*k) '2:' colchar(2*k+1) '2']).Merge();
end
sh.Range('A4:A7').HorizontalAlignment = -4131;   % xlLeft

set_border(sh, 'B2:M2', 8, 2);   % xlEdgeTop
set_border(sh, 'B3:M3', 9, 2);   % xlEdgeBottom
set_border(sh, 'A7:M7', 9, 2);
set_fmt(sh, 'B4:M6', '0.000');
set_fmt(sh, 'B7:M7', '0');

[~,cLS]  = max(m(2,:));
[~,cLL]  = max(m(4,:));
sh.Range([colchar(cLS+1) '5']).Font.Bold = true;
sh.Range([colchar(cLL+1) '7']).Font.Bold = true;

set_widths(sh, {24,10,10,10,10,13,13,13,13,10,10,14,14});
sh.Rows.Item(1).RowHeight = 22;
sh.Rows.Item(2).RowHeight = 34;
sh.Rows.Item(7).RowHeight = 30;
end

% -------------------------------------------------------------------------
function write_table2(sh, T2)
apply_base_style(sh, 'A1:J1', 'A1:J6');
sh.Range('A1').Value = 'Table 2 Scoring Metrics for shrinkage factor';

lam = T2.lambda.';
hdr = cell(1,10);
hdr{1} = 'λ';
for k = 1:9
    hdr{k+1} = lam(k);
end
sh.Range('A2:J2').Value = hdr;

m = [lam; T2.QS.'; T2.LS.'; T2.SS.'; T2.loglik.'];
body = cell(4,10);
body(:,1) = {'QS'; 'LS'; 'SS'; ['BMA' char(10) 'log-likelihood']};
for k = 1:9
    for r = 1:3
        body{r,k+1} = m(r+1,k);
    end
    body{4,k+1} = m(5,k);
end
sh.Range('A3:J6').Value = body;
sh.Range('A2').Font.Italic = true;
sh.Range('A3:A6').HorizontalAlignment = -4131;

set_border(sh, 'A2:J2', 8, 2);
set_border(sh, 'A2:J2', 9, 2);
set_border(sh, 'A6:J6', 9, 2);
set_fmt(sh, 'B2:J2', '0.0');
set_fmt(sh, 'B3:J5', '0.000');
set_fmt(sh, 'B6:J6', '0');

set_widths(sh, {22,9,9,9,9,9,9,9,9,9});
sh.Rows.Item(1).RowHeight = 22;
sh.Rows.Item(6).RowHeight = 30;
end

% -------------------------------------------------------------------------
function write_table3(sh, T3)
apply_base_style(sh, 'A1:J1', 'A1:J5');
sh.Range('A1').Value = 'Table 3 Weights of hydrological models';

models = {'XAJ','GR4J','HYMOD','M1','M2','M3','M4','M5','M6'};
hdr = [{'Weight'}, models];
sh.Range('A2:J2').Value = hdr;

body = cell(3,10);
body{1,1} = ['Traditional BMA' char(10) 'weight'];
body{2,1} = ['DBMA average' char(10) 'weight in T' char(8338)];  % Tₒ
body{3,1} = ['DBMA average' char(10) 'weight in T' char(8347)];  % Tₛ
body(1,2:10) = num2cell(T3.BMA_fixed.');
body(2,2:10) = num2cell(T3.DBMA_op_mean.');
body(3,2:10) = num2cell(T3.DBMA_te_mean.');
sh.Range('A3:J5').Value = body;
sh.Range('A3:A5').HorizontalAlignment = -4131;

set_border(sh, 'A2:J2', 8, 2);
set_border(sh, 'A2:J2', 9, 2);
set_border(sh, 'A5:J5', 9, 2);
set_fmt(sh, 'B3:J5', '0.000');

set_widths(sh, {32,9,9,10,8,8,8,8,8,8});
sh.Rows.Item(1).RowHeight = 22;
sh.Rows.Item(3).RowHeight = 30;
sh.Rows.Item(4).RowHeight = 30;
sh.Rows.Item(5).RowHeight = 30;
end

% -------------------------------------------------------------------------
function write_table4(sh, T4det)
apply_base_style(sh, 'A1:N1', 'A1:N10');
sh.Range('A1').Value = 'Table 4 Deterministic evaluation metrics in validation period';

models = {'XAJ','GR4J','HYMOD','M1','M2','M3','M4','M5','M6','BMA','DBMA'};
hdr = [{'Periods'}, {['Evaluation' char(10) 'metrics']}, models];
sh.Range('A2:N2').Value = hdr;

metricNames = {'NSE','KGE','REP (%)','REV (%)'};
periods = {'Operational','Testing'};
body = cell(8,14);
for p = 1:2
    for r = 1:4
        row = (p-1)*4 + r;
        body{row,2} = metricNames{r};
        for c = 1:numel(models)
            idx = find(strcmp(T4det.period, periods{p}) & ...
                       strcmp(T4det.model, models{c}), 1);
            if isempty(idx)
                error('Table 4: missing %s / %s', periods{p}, models{c});
            end
            switch r
                case 1, val = T4det.NSE(idx);
                case 2, val = T4det.KGE(idx);
                case 3, val = T4det.REP_abs(idx);
                case 4, val = T4det.REV_abs(idx);
            end
            body{row,c+2} = val;
        end
    end
end
sh.Range('A3:N10').Value = body;
sh.Range('A3:A6').Merge();
sh.Range('A3').Value = ['Operational' char(10) 'period'];
sh.Range('A7:A10').Merge();
sh.Range('A7').Value = ['Testing' char(10) 'period'];

set_border(sh, 'A2:N2', 8, 2);
set_border(sh, 'A2:N2', 9, 2);
set_border(sh, 'A10:N10', 9, 2);
set_fmt(sh, 'C3:N10', '0.000');

set_widths(sh, [{18,18}, repmat({10},1,12)]);
sh.Rows.Item(1).RowHeight = 22;
sh.Rows.Item(2).RowHeight = 34;
for r = 3:10
    sh.Rows.Item(r).RowHeight = 18;
end
end

% -------------------------------------------------------------------------
function write_table5(sh, T5)
apply_base_style(sh, 'A1:E1', 'A1:E7');
sh.Range('A1').Value = 'Table 5 RMSE results of the BMA and DBMA models (m³/s)';

sh.Range('A2:A3').Merge();
sh.Range('A2').Value = ['Flow' char(10) 'ranges'];
sh.Range('B2:C2').Merge();
sh.Range('B2').Value = 'Operational period';
sh.Range('D2:E2').Merge();
sh.Range('D2').Value = 'Testing period';
sh.Range('B3').Value = 'BMA';
sh.Range('C3').Value = 'DBMA';
sh.Range('D3').Value = 'BMA';
sh.Range('E3').Value = 'DBMA';

body = cell(4,5);
body(:,1) = T5.flowRange;
body(:,2:5) = num2cell(T5{:,2:5});
sh.Range('A4:E7').Value = body;

set_border(sh, 'A2:E2', 8, 2);
set_border(sh, 'A3:E3', 9, 2);
set_border(sh, 'A7:E7', 9, 2);
set_fmt(sh, 'B4:E7', '0.000');

set_widths(sh, {16,13,13,13,13});
sh.Rows.Item(1).RowHeight = 22;
sh.Rows.Item(2).RowHeight = 24;
for r = 4:7
    sh.Rows.Item(r).RowHeight = 18;
end
end

% -------------------------------------------------------------------------
function write_table6(sh, T6)
apply_base_style(sh, 'A1:E1', 'A1:E9');
sh.Range('A1').Value = 'Table 6 Probability forecast evaluation metrics of BMA and DBMA models';

sh.Range('A2:A3').Merge();
sh.Range('A2').Value = 'Metrics';
sh.Range('B2:C2').Merge();
sh.Range('B2').Value = 'Operational period';
sh.Range('D2:E2').Merge();
sh.Range('D2').Value = 'Testing period';
sh.Range('B3').Value = 'BMA';
sh.Range('C3').Value = 'DBMA';
sh.Range('D3').Value = 'BMA';
sh.Range('E3').Value = 'DBMA';

metricLab = {'R₁','QS','LS','SS','CRPS','CRC'};
body = cell(6,5);
body(:,1) = metricLab(:);
body(:,2:5) = num2cell(T6{:,2:5});
sh.Range('A4:E9').Value = body;

set_border(sh, 'A2:E2', 8, 2);
set_border(sh, 'A3:E3', 9, 2);
set_border(sh, 'A9:E9', 9, 2);
set_fmt(sh, 'B4:E9', '0.000');

set_widths(sh, {14,13,13,13,13});
sh.Rows.Item(1).RowHeight = 22;
sh.Rows.Item(2).RowHeight = 24;
for r = 4:9
    sh.Rows.Item(r).RowHeight = 18;
end
end

% -------------------------------------------------------------------------
function apply_base_style(sh, titleRange, lastRange)
% Common paper-like style: Times New Roman, centered, wrapped, landscape.
sh.Cells.Font.Name = 'Times New Roman';
sh.Cells.Font.Size = 10;
sh.Cells.HorizontalAlignment = -4108;   % xlCenter
sh.Cells.VerticalAlignment = -4108;
sh.Range(lastRange).WrapText = true;
sh.Range(titleRange).Merge();
sh.Range(titleRange).HorizontalAlignment = -4108;
sh.Range(titleRange).Font.Bold = false;
sh.PageSetup.Orientation = 2;           % xlLandscape
sh.PageSetup.Zoom = false;
sh.PageSetup.FitToPagesWide = 1;
sh.PageSetup.FitToPagesTall = false;
end

% -------------------------------------------------------------------------
function set_border(sh, addr, edge, weight)
rng = sh.Range(addr);
brd = rng.Borders;
brd.Item(edge).LineStyle = 1;          % xlContinuous
brd.Item(edge).Weight = weight;        % 2 = xlThin
end

% -------------------------------------------------------------------------
function set_fmt(sh, addr, fmt)
sh.Range(addr).NumberFormat = fmt;
end

% -------------------------------------------------------------------------
function set_widths(sh, widths)
for k = 1:numel(widths)
    c = colchar(k);
    sh.Range([c ':' c]).ColumnWidth = widths{k};
end
end

% -------------------------------------------------------------------------
function s = colchar(n)
%COLCHAR Convert a 1-based column index to Excel column letters.
s = '';
while n > 0
    r = mod(n-1, 26);
    s = [char(65+r) s]; %#ok<AGROW>
    n = floor((n-1)/26);
end
end

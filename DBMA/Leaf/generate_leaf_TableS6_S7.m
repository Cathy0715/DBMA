function generate_leaf_TableS6_S7()
% GENERATE_LEAF_TABLES6_S7  Build Leaf River diagnostic tables S6/S7 in the
%   format of wjb Tables S2/S3.  No MCMC recalculation -- reads the existing
%   per-configuration diagnostic CSVs produced by leaf_run_all.m.
%
%   Table S6 (like wjb Table S2): 5 statistics x 12 configurations,
%       two-level header (6 distributions x Single/Group), three-line rules.
%   Table S7 (like wjb Table S3): parameter-level diagnostics for the
%       selected configuration (lognormal, group heteroscedastic, seed 46802).
%
%   Source : <Leaf>/diag_lognormal_V4_s46802.csv          (reported config)
%            <Leaf>/Leaf T12000/diag_<config>.csv          (other 11 configs)
%            <Leaf>/Leaf T12000/seeds.csv                  (config -> seed)
%   Output : <Leaf>/Table_S6.xlsx  (sheets 'Table S6' + 'Full data')
%            <Leaf>/Table_S7.xlsx  (sheet  'Table S7')
%
%   Run:  generate_leaf_TableS6_S7

HERE = fileparts(mfilename('fullpath'));
SUB  = fullfile(HERE,'Leaf T12000');

% ---------- config list (Table-1 column order) ----------------------------
distOrder = {'normal','lognormal','gnormal','tnormal','gamma','gev'};
distLabel = {'Normal','Lognormal','Generalized normal', ...
             'Truncated normal','Gamma','Generalized extreme value'};
varLabel  = {'Single','Group'};
statName  = {'Max rank-normalized split R-hat','Max folded R-hat', ...
             'Min bulk ESS','Min tail ESS','No. of R-hat > 1.01'};

% seed map from seeds.csv
seedFile = fullfile(SUB,'seeds.csv');
raw = strtrim(fileread(seedFile));
L = strsplit(raw,newline);
hdr = strsplit(strtrim(L{1}),',');
ci = @(name) find(strcmp(hdr,name),1);
seedMap = containers.Map('KeyType','char','ValueType','double');
for k=2:numel(L)
    f = strsplit(strtrim(L{k}),',');
    if numel(f) < ci('tag'), continue; end
    baseTag = sprintf('%s_V%s',f{ci('shape')},f{ci('VAR')});
    seedMap(baseTag) = str2double(f{ci('seed')});
end

% ---------- read one diag CSV: param,Rhat,Rhat_rank,Rhat_fold,bulkESS,tailESS
readDiag = @(fp) read_diag_csv(fp);
cfgTag = cell(12,1); cfgSeed = zeros(12,1); D = cell(12,1);
for d = 1:6
    for v = 1:2
        j = (d-1)*2 + v;
        tag = sprintf('%s_V%d',distOrder{d}, v+2);
        cfgTag{j} = tag;
        if seedMap.isKey(tag), cfgSeed(j) = seedMap(tag); end
        if seedMap.isKey(tag)
            fp = fullfile(SUB,['diag_' tag '_s' num2str(seedMap(tag)) '.csv']);
        else
            fp = fullfile(SUB,['diag_' tag '.csv']);
        end
        if strcmp(tag,'lognormal_V4') && ~exist(fp,'file')
            fp = fullfile(HERE,'diag_lognormal_V4_s46802.csv');
        end
        if ~exist(fp,'file'), error('TableS6/S7: missing %s',fp); end
        D{j} = readDiag(fp);
    end
end

% ---------- Table S6 : 5 x 12 ---------------------------------------------
M = zeros(5,12);
for j = 1:12
    t = D{j};
    M(1,j) = max(t.Rhat_rank);
    M(2,j) = max(t.Rhat_fold);
    M(3,j) = min(t.bulkESS);
    M(4,j) = min(t.tailESS);
    M(5,j) = sum(max(t.Rhat_rank,t.Rhat_fold) > 1.01);
end

xlsx6 = fullfile(HERE,'Table_S6.xlsx');
try
    if exist(xlsx6,'file')
        try, fid=fopen(xlsx6,'r+'); fclose(fid);
        catch, xlsx6 = fullfile(HERE,'Table_S6_new.xlsx'); end
    end
    if exist(xlsx6,'file'), delete(xlsx6); end
    xls = actxserver('Excel.Application');
    xls.Visible = false; xls.DisplayAlerts = false;
    wb = xls.Workbooks.Add();
    while wb.Worksheets.Count > 1, wb.Worksheets.Item(wb.Worksheets.Count).Delete(); end

    sh = wb.Worksheets.Item(1); sh.Name = 'Table S6';
    style_sheet(sh);
    sh.Range('A1:M1').Merge();
    sh.Range('A1').Value = ['Table S6  Rank-normalized split R-hat, folded R-hat, bulk ESS ' ...
        'and tail ESS for the 12 candidate marginal-distribution configurations ' ...
        'in the Leaf River basin'];
    sh.Range('A1').WrapText = true; sh.Rows.Item(1).RowHeight = 30;

    for d = 1:6
        c1 = 2*(d-1)+2; c2 = c1+1;
        sh.Range([colchar(c1) '2:' colchar(c2) '2']).Merge();
        sh.Range([colchar(c1) '2']).Value = distLabel{d};
        sh.Range([colchar(c1) '3']).Value = varLabel{1};
        sh.Range([colchar(c2) '3']).Value = varLabel{2};
    end
    for k = 1:5
        rr = 3+k;
        sh.Range(['A' num2str(rr)]).Value = statName{k};
        sh.Range(['A' num2str(rr)]).HorizontalAlignment = -4131;
        for j = 1:12
            sh.Range([colchar(j+1) num2str(rr)]).Value = M(k,j);
            sh.Range([colchar(j+1) num2str(rr)]).NumberFormat = ternary(k<=2,'0.000','0.0');
        end
    end
    three_lines(sh,'A2:M2','A3:M3','A8:M8');
    sh.Range('A:A').ColumnWidth = 34;
    for d=1:6
        sh.Range([colchar(2*(d-1)+2) ':' colchar(2*(d-1)+3)]).ColumnWidth = 13;
    end
    page_setup(sh);
    sh.Range('A10').Value = ['R-hat = rank-normalized split R-hat and folded R-hat (Vehtari et al., 2021); ' ...
        'the selected configuration is lognormal with group heteroscedastic variance (seed 46802).'];
    sh.Range('A10:M10').Merge(); sh.Range('A10').WrapText = true;
    sh.Rows.Item(10).RowHeight = 30;

    % full data sheet
    sh2 = wb.Worksheets.Add([],sh); sh2.Name = 'Full data'; style_sheet(sh2);
    hdrF = {'Configuration','Seed','Parameter','Rank-normalized split R-hat', ...
            'Folded R-hat','Bulk ESS','Tail ESS'};
    rows = 0; for j=1:12, rows = rows + numel(D{j}.param); end
    full = cell(rows+1,numel(hdrF)); full(1,:) = hdrF;
    rr = 2;
    for j = 1:12
        t = D{j};
        for i = 1:numel(t.param)
            full{rr,1} = cfgTag{j};  full{rr,2} = cfgSeed(j);
            full{rr,3} = t.param{i}; full{rr,4} = t.Rhat_rank(i);
            full{rr,5} = t.Rhat_fold(i); full{rr,6} = t.bulkESS(i);
            full{rr,7} = t.tailESS(i); rr = rr + 1;
        end
    end
    sh2.Range(sprintf('A1:G%d',rows+1)).Value = full;
    sh2.Range('A1:G1').Borders.Item(8).LineStyle = 1;
    sh2.Range('A1:G1').Borders.Item(8).Weight = 4;
    sh2.Range('A1:G1').Borders.Item(9).LineStyle = 1;
    sh2.Range('A1:G1').Borders.Item(9).Weight = 2;
    sh2.Range(sprintf('A%d:G%d',rows+1,rows+1)).Borders.Item(9).LineStyle = 1;
    sh2.Range(sprintf('A%d:G%d',rows+1,rows+1)).Borders.Item(9).Weight = 4;
    sh2.Range(sprintf('D2:G%d',rows+1)).NumberFormat = '0.0';
    widths = [22 10 12 24 14 14 14];
    for k=1:numel(widths), sh2.Range([colchar(k) ':' colchar(k)]).ColumnWidth = widths(k); end
    page_setup(sh2);

    wb.SaveAs(xlsx6,51); wb.Close(false); xls.Quit(); delete(xls);
    fprintf('written: %s  (5x12 summary, %d parameter rows)\n',xlsx6,rows);
catch ME
    fprintf('Table S6 export failed: %s | %s\n',ME.message,ME.identifier);
    for ii=1:numel(ME.stack), fprintf('  at %s line %d\n',ME.stack(ii).name,ME.stack(ii).line); end
    try, wb.Close(false); xls.Quit(); delete(xls); catch, end
end

% ---------- Table S7 : reported config parameter-level ------------------
sel = readDiag(fullfile(HERE,'diag_lognormal_V4_s46802.csv'));
n = numel(sel.param);
% diag CSV stores generic labels p1..pN; replace with the actual parameter
% names used in Figures S6/S7: w1-w8 = BMA weights, c1-c8 = variance coeffs.
for i = 1:n
    if i <= 8
        sel.param{i} = sprintf('w%d',i);
    else
        sel.param{i} = sprintf('c%d',i-8);
    end
end
xlsx7 = fullfile(HERE,'Table_S7.xlsx');
try
    if exist(xlsx7,'file')
        try, fid=fopen(xlsx7,'r+'); fclose(fid);
        catch, xlsx7 = fullfile(HERE,'Table_S7_new.xlsx'); end
    end
    if exist(xlsx7,'file'), delete(xlsx7); end
    xls = actxserver('Excel.Application');
    xls.Visible = false; xls.DisplayAlerts = false;
    wb = xls.Workbooks.Add();
    while wb.Worksheets.Count > 1, wb.Worksheets.Item(wb.Worksheets.Count).Delete(); end
    sh = wb.Worksheets.Item(1); sh.Name = 'Table S7'; style_sheet(sh);
    sh.Range('A1:E1').Merge();
    sh.Range('A1').Value = ['Table S7. Rank-normalized split R-hat, folded R-hat, bulk ESS ' ...
        'and tail ESS for the 16 parameters of the lognormal distribution with ' ...
        'group heteroscedastic variance in the Leaf River basin'];
    sh.Range('A1').WrapText = true; sh.Rows.Item(1).RowHeight = 30;
    sh.Range('B2:C2').Merge(); sh.Range('B2').Value = 'R-hat';
    sh.Range('D2:E2').Merge(); sh.Range('D2').Value = 'Effective sample size (ESS)';
    sh.Range('A3').Value='Parameter'; sh.Range('B3').Value='Rank-normalized split';
    sh.Range('C3').Value='Folded'; sh.Range('D3').Value='Bulk'; sh.Range('E3').Value='Tail';
    for i=1:n
        rr=3+i;
        sh.Range(['A' num2str(rr)]).Value = sel.param{i};
        sh.Range(['B' num2str(rr)]).Value = sel.Rhat_rank(i);
        sh.Range(['C' num2str(rr)]).Value = sel.Rhat_fold(i);
        sh.Range(['D' num2str(rr)]).Value = sel.bulkESS(i);
        sh.Range(['E' num2str(rr)]).Value = sel.tailESS(i);
    end
    sh.Range(sprintf('B4:C%d',3+n)).NumberFormat = '0.000';
    sh.Range(sprintf('D4:E%d',3+n)).NumberFormat = '0.0';
    three_lines(sh,'A2:E2','A3:E3',sprintf('A%d:E%d',3+n,3+n));
    widths = [16 24 12 14 14];
    for k=1:numel(widths), sh.Range([colchar(k) ':' colchar(k)]).ColumnWidth=widths(k); end
    page_setup(sh);
    noteRow = 5+n;
    sh.Range(['A' num2str(noteRow)]).Value = ...
        'R-hat = rank-normalized split R-hat and folded R-hat (Vehtari et al., 2021). The selected configuration is lognormal with group heteroscedastic variance (seed 46802); w1-w8 denote the BMA weights and c1-c8 the variance coefficients.';
    sh.Range(sprintf('A%d:E%d',noteRow,noteRow)).Merge();
    sh.Range(['A' num2str(noteRow)]).WrapText = true;
    sh.Rows.Item(noteRow).RowHeight = 30;
    wb.SaveAs(xlsx7,51); wb.Close(false); xls.Quit(); delete(xls);
    fprintf('written: %s  (%d parameter rows)\n',xlsx7,n);
catch ME
    fprintf('Table S7 export failed: %s | %s\n',ME.message,ME.identifier);
    for ii=1:numel(ME.stack), fprintf('  at %s line %d\n',ME.stack(ii).name,ME.stack(ii).line); end
    try, wb.Close(false); xls.Quit(); delete(xls); catch, end
end
end

% ===================== local helpers =====================
function t = read_diag_csv(fp)
raw = strtrim(fileread(fp)); L = strsplit(raw,newline);
h = strsplit(strtrim(L{1}),',');
c = @(name) find(strcmp(h,name),1);
n = numel(L)-1;
t.param = cell(n,1);
t.Rhat_rank = zeros(n,1); t.Rhat_fold = zeros(n,1);
t.bulkESS = zeros(n,1); t.tailESS = zeros(n,1);
for i=1:n
    f = strsplit(strtrim(L{i+1}),',');
    t.param{i} = f{c('param')};
    t.Rhat_rank(i) = str2double(f{c('Rhat_rank')});
    t.Rhat_fold(i) = str2double(f{c('Rhat_fold')});
    t.bulkESS(i)  = str2double(f{c('bulkESS')});
    t.tailESS(i)  = str2double(f{c('tailESS')});
end
end

function style_sheet(sh)
sh.Cells.Font.Name = 'Times New Roman'; sh.Cells.Font.Size = 10;
sh.Cells.HorizontalAlignment = -4108; sh.Cells.VerticalAlignment = -4108;
end

function three_lines(sh,r1,r2,r3)
sh.Range(r1).Borders.Item(8).LineStyle = 1; sh.Range(r1).Borders.Item(8).Weight = 4;
sh.Range(r2).Borders.Item(9).LineStyle = 1; sh.Range(r2).Borders.Item(9).Weight = 2;
sh.Range(r3).Borders.Item(9).LineStyle = 1; sh.Range(r3).Borders.Item(9).Weight = 4;
end

function page_setup(sh)
sh.PageSetup.Orientation = 2; sh.PageSetup.Zoom = false;
sh.PageSetup.FitToPagesWide = 1; sh.PageSetup.FitToPagesTall = false;
end

function s = colchar(n)
s=''; while n>0, r=mod(n-1,26); s=[char(65+r) s]; n=floor((n-1)/26); end
end

function y = ternary(cond,a,b)
if cond, y=a; else, y=b; end
end

function generate_TableS2()
% GENERATE_TABLES2  Build Table S2 (MCMC convergence diagnostics) from the
%   existing edge-distribution diagnostic CSV.  No MCMC recalculation.
%
%   Table S2 follows the layout of Table 1 in the manuscript:
%     rows    = five diagnostic statistics
%     columns = 6 marginal distributions x 2 variance settings (Single/Group)
%     two-level header with merged distribution names and three-line rules.
%
%   Source : <wjb>/Marg Dis Ana/results/diag_params.csv
%             12 configurations (6 distributions x 2 variance settings),
%             204 parameter rows. Columns used:
%               bulkR  = rank-normalized split R-hat (Vehtari et al., 2021)
%               foldR  = folded rank-normalized split R-hat
%               maxR   = max(bulkR, foldR)
%               ESSrank = bulk ESS
%               ESStail = tail ESS
%
%   Output : <wjb>/TableS2.xlsx  (two sheets)
%              'Table S2'   : Table-1-style diagnostic summary
%              'Full data'  : all 204 parameter-level rows
%
%   Run:  cd wjb; generate_TableS2

HERE = fileparts(mfilename('fullpath'));
csv  = fullfile(HERE,'Marg Dis Ana','results','diag_params.csv');
if ~exist(csv,'file'), error('TableS2: cannot find %s',csv); end

% --- manual CSV parse (avoids MATLAB locale treating ',' as decimal) -------
raw = strtrim(fileread(csv));
L   = strsplit(raw, newline);
hdr = strsplit(strtrim(L{1}), ',');
col = @(name) find(strcmp(hdr,name),1);
C = cell(numel(L)-1, numel(hdr));
for i = 2:numel(L)
    C(i-1,:) = strsplit(strtrim(L{i}), ',');
end
shape  = C(:,col('shape'));
varNo  = cellfun(@str2double, C(:,col('var')));
seed   = cellfun(@str2double, C(:,col('seed')));
pInd   = cellfun(@str2double, C(:,col('p')));
param  = C(:,col('param'));
bulkR  = cellfun(@str2double, C(:,col('bulkR')));
foldR  = cellfun(@str2double, C(:,col('foldR')));
maxR   = cellfun(@str2double, C(:,col('maxR')));
ESSr   = cellfun(@str2double, C(:,col('ESSrank')));
ESSt   = cellfun(@str2double, C(:,col('ESStail')));
MCSE   = cellfun(@str2double, C(:,col('MCSE')));
nRow   = numel(shape);

cfg = cell(nRow,1);
for i = 1:nRow
    cfg{i} = sprintf('%s_V%d', shape{i}, varNo(i));
end

% --- statistics per configuration, in Table 1 column order ----------------
distOrder = {'normal','lognormal','gnormal','tnormal','gamma','gev'};
distLabel = {'Normal','Lognormal','Generalized normal', ...
             'Truncated normal','Gamma','Generalized extreme value'};
varLabel  = {'Single','Group'};
nStat = 5;
statName = {'Max rank-normalized split R-hat','Max folded R-hat', ...
            'Min bulk ESS','Min tail ESS','No. of R-hat > 1.01'};
M = zeros(nStat, 12);
for d = 1:6
    for v = 1:2
        j = (d-1)*2 + v;
        r = strcmp(shape,distOrder{d}) & varNo == (v+2);   % V3=Single, V4=Group
        if ~any(r), error('TableS2: no rows for %s V%d',distOrder{d},v+2); end
        M(1,j) = max(bulkR(r));
        M(2,j) = max(foldR(r));
        M(3,j) = min(ESSr(r));
        M(4,j) = min(ESSt(r));
        M(5,j) = sum(max(bulkR(r),foldR(r)) > 1.01);
    end
end

% --- Excel export ----------------------------------------------------------
xlsx = fullfile(HERE,'TableS2.xlsx');
try
    % if target is locked by an open preview, write to a temp name first
    try
        fid = fopen(xlsx,'r+'); fclose(fid);
    catch
        xlsx = fullfile(HERE,'TableS2_new.xlsx');
    end
    if exist(xlsx,'file'), delete(xlsx); end
    xls = actxserver('Excel.Application');
    xls.Visible = false;
    xls.DisplayAlerts = false;
    wb = xls.Workbooks.Add();
    while wb.Worksheets.Count > 1, wb.Worksheets.Item(wb.Worksheets.Count).Delete(); end

    % ---- sheet 1: Table-1-style summary -----------------------------------
    sh = wb.Worksheets.Item(1);
    sh.Name = 'Table S2';
    sh.Cells.Font.Name = 'Times New Roman';
    sh.Cells.Font.Size = 10;
    sh.Cells.HorizontalAlignment = -4108;
    sh.Cells.VerticalAlignment   = -4108;

    % title (row 1, merged A1:M1)
    sh.Range('A1:M1').Merge();
    sh.Range('A1').Value = ['Table S2  Rank-normalized split R-hat, folded R-hat, bulk ESS ' ...
        'and tail ESS for the 12 candidate marginal-distribution configurations'];
    sh.Range('A1').WrapText = true;
    sh.Rows.Item(1).RowHeight = 30;

    % two-level header (rows 2-3)
    for d = 1:6
        c1 = 2*(d-1)+2;  c2 = c1+1;
        rng = [colchar(c1) '2:' colchar(c2) '2'];
        sh.Range(rng).Merge();
        sh.Range([colchar(c1) '2']).Value = distLabel{d};
        sh.Range([colchar(c1) '3']).Value = varLabel{1};
        sh.Range([colchar(c2) '3']).Value = varLabel{2};
    end

    % body: 5 statistics x 12 columns (rows 4-8)
    for k = 1:nStat
        rr = 3+k;
        sh.Range(['A' num2str(rr)]).Value = statName{k};
        sh.Range(['A' num2str(rr)]).HorizontalAlignment = -4131;
        for j = 1:12
            sh.Range([colchar(j+1) num2str(rr)]).Value = M(k,j);
        end
    end

    % number formats
    for k = 1:nStat
        rr = 3+k;
        fmt = ternary(k<=2,'0.000',ternary(k<=4,'0.000','0'));
        sh.Range(['B' num2str(rr) ':M' num2str(rr)]).NumberFormat = fmt;
    end

    % three-line rules (same as Table 1)
    sh.Range('A2:M2').Borders.Item(8).LineStyle = 1;   % top of header
    sh.Range('A2:M2').Borders.Item(8).Weight = 4;
    sh.Range('A3:M3').Borders.Item(9).LineStyle = 1;   % bottom of header
    sh.Range('A3:M3').Borders.Item(9).Weight = 2;
    sh.Range('A8:M8').Borders.Item(9).LineStyle = 1;   % bottom of table
    sh.Range('A8:M8').Borders.Item(9).Weight = 4;

    % column widths / page setup
    sh.Range('A:A').ColumnWidth = 34;
    for d = 1:6
        sh.Range([colchar(2*(d-1)+2) ':' colchar(2*(d-1)+3)]).ColumnWidth = 13;
    end
    sh.PageSetup.Orientation = 2;
    sh.PageSetup.Zoom = false;
    sh.PageSetup.FitToPagesWide = 1;
    sh.PageSetup.FitToPagesTall = false;

    % note row 10
    sh.Range('A10').Value = ...
        'R-hat = rank-normalized split R-hat and folded R-hat (Vehtari et al., 2021); the selected configuration is generalized normal with group heteroscedastic variance (seed 7123).';
    sh.Range('A10:M10').Merge();
    sh.Range('A10').WrapText = true;
    sh.Rows.Item(10).RowHeight = 30;

    % ---- sheet 2: full parameter-level data --------------------------------
    sh2 = wb.Worksheets.Add( [], sh );
    sh2.Name = 'Full data';
    hdrF = {'Configuration','Seed','p','Parameter', ...
            'Rank-normalized split R-hat','Folded R-hat','Max R-hat', ...
            'Bulk ESS','Tail ESS','MCSE'};
    full = cell(nRow+1, numel(hdrF));
    for c = 1:numel(hdrF), full{1,c} = hdrF{c}; end
    for i = 1:nRow
        full{i+1,1} = cfg{i};
        full{i+1,2} = seed(i);
        full{i+1,3} = pInd(i);
        full{i+1,4} = param{i};
        full{i+1,5} = bulkR(i);
        full{i+1,6} = foldR(i);
        full{i+1,7} = maxR(i);
        full{i+1,8} = ESSr(i);
        full{i+1,9} = ESSt(i);
        full{i+1,10} = MCSE(i);
    end
    sh2.Cells.Font.Name = 'Times New Roman';
    sh2.Cells.Font.Size = 10;
    sh2.Cells.HorizontalAlignment = -4108;
    sh2.Cells.VerticalAlignment   = -4108;
    sh2.Range('A1:J1').Merge();
    sh2.Range('A1').Value = ...
        'Parameter-level rank-normalized split R-hat, folded R-hat, bulk ESS and tail ESS for all 12 configurations';
    sh2.Range('A1').WrapText = true;
    sh2.Rows.Item(1).RowHeight = 30;
    sh2.Range(sprintf('A2:J%d',nRow+2)).Value = full;
    sh2.Range('A2:J2').Borders.Item(8).LineStyle = 1;
    sh2.Range('A2:J2').Borders.Item(8).Weight = 4;
    sh2.Range('A2:J2').Borders.Item(9).LineStyle = 1;
    sh2.Range('A2:J2').Borders.Item(9).Weight = 2;
    sh2.Range(sprintf('A%d:J%d',nRow+2,nRow+2)).Borders.Item(9).LineStyle = 1;
    sh2.Range(sprintf('A%d:J%d',nRow+2,nRow+2)).Borders.Item(9).Weight = 4;
    for c = [5 6 7 8 9 10]
        fmt = ternary(c<=7,'0.000',ternary(c==10,'0.000','0.000'));
        sh2.Range(sprintf('%s3:%s%d',colchar(c),colchar(c),nRow+2)).NumberFormat = fmt;
    end
    widths = [22 10 6 12 22 14 12 14 14 12];
    for k = 1:numel(widths)
        sh2.Range([colchar(k) ':' colchar(k)]).ColumnWidth = widths(k);
    end
    sh2.PageSetup.Orientation = 2;
    sh2.PageSetup.Zoom = false;
    sh2.PageSetup.FitToPagesWide = 1;
    sh2.PageSetup.FitToPagesTall = false;

    wb.SaveAs(xlsx,51);
    wb.Close(false);
    xls.Quit();
    delete(xls);
    fprintf('written: %s  (5x12 summary, %d parameter rows)\n', xlsx, nRow);
catch ME
    fprintf('Excel export failed: %s | %s\n',ME.message,ME.identifier);
    for ii=1:numel(ME.stack), fprintf('  at %s line %d\n',ME.stack(ii).name,ME.stack(ii).line); end
    try, wb.Close(false); xls.Quit(); delete(xls); catch, end
end
end

function s = colchar(n)
s='';
while n>0
    r=mod(n-1,26); s=[char(65+r) s]; n=floor((n-1)/26);
end
end

function y = ternary(cond,a,b)
if cond, y = a; else, y = b; end
end

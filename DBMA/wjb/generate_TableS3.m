function generate_TableS3()
% GENERATE_TABLES3  Build Table S3: parameter-level convergence diagnostics
%   for the selected marginal-distribution configuration (generalized normal,
%   group heteroscedastic variance, seed 7123), 27 parameters.
%
%   Layout follows Table S2 (Table 1 style): merged title, two-level header,
%   three-line rules, Times New Roman 10.
%
%   Source : <wjb>/Marg Dis Ana/results/diag_params.csv (no MCMC recalculation)
%   Output : <wjb>/TableS3.xlsx
%
%   Run:  cd wjb; generate_TableS3

HERE = fileparts(mfilename('fullpath'));
csv  = fullfile(HERE,'Marg Dis Ana','results','diag_params.csv');
if ~exist(csv,'file'), error('TableS3: cannot find %s',csv); end

% --- manual CSV parse (avoids MATLAB locale treating ',' as decimal) -------
raw = strtrim(fileread(csv));
L   = strsplit(raw, newline);
hdr = strsplit(strtrim(L{1}), ',');
col = @(name) find(strcmp(hdr,name),1);
C = cell(numel(L)-1, numel(hdr));
for i = 2:numel(L)
    C(i-1,:) = strsplit(strtrim(L{i}), ',');
end

% --- selected configuration: generalized normal, V4, seed 7123 ------------
sel = strcmp(C(:,col('file')), 'chain_T12000_gnormal_V4_s7123.mat');
idx = find(sel);
[~,ord] = sort(cellfun(@str2double, C(idx,col('p'))));
idx = idx(ord);
n = numel(idx);
if n ~= 27, error('TableS3: expected 27 parameters, found %d',n); end

param = C(idx,col('param'));
bulkR = cellfun(@str2double, C(idx,col('bulkR')));
foldR = cellfun(@str2double, C(idx,col('foldR')));
ESSr  = cellfun(@str2double, C(idx,col('ESSrank')));
ESSt  = cellfun(@str2double, C(idx,col('ESStail')));

% --- Excel export ----------------------------------------------------------
xlsx = fullfile(HERE,'TableS3.xlsx');
try
    try
        fid = fopen(xlsx,'r+'); fclose(fid);
    catch
        xlsx = fullfile(HERE,'TableS3_new.xlsx');
    end
    if exist(xlsx,'file'), delete(xlsx); end
    xls = actxserver('Excel.Application');
    xls.Visible = false;
    xls.DisplayAlerts = false;
    wb = xls.Workbooks.Add();
    while wb.Worksheets.Count > 1, wb.Worksheets.Item(wb.Worksheets.Count).Delete(); end

    sh = wb.Worksheets.Item(1);
    sh.Name = 'Table S3';
    sh.Cells.Font.Name = 'Times New Roman';
    sh.Cells.Font.Size = 10;
    sh.Cells.HorizontalAlignment = -4108;
    sh.Cells.VerticalAlignment   = -4108;

    % title (row 1, merged A1:E1)
    sh.Range('A1:E1').Merge();
    sh.Range('A1').Value = ['Table S3. Rank-normalized split R-hat, folded R-hat, bulk ESS ' ...
        'and tail ESS for the 27 parameters of the generalized normal ' ...
        'distribution with group heteroscedastic variance in the Wangjiaba interval basin'];
    sh.Range('A1').WrapText = true;
    sh.Rows.Item(1).RowHeight = 30;

    % two-level header (rows 2-3)
    sh.Range('B2:C2').Merge();
    sh.Range('B2').Value = 'R-hat';
    sh.Range('D2:E2').Merge();
    sh.Range('D2').Value = 'Effective sample size (ESS)';
    sh.Range('A3').Value = 'Parameter';
    sh.Range('B3').Value = 'Rank-normalized split';
    sh.Range('C3').Value = 'Folded';
    sh.Range('D3').Value = 'Bulk';
    sh.Range('E3').Value = 'Tail';

    % body: 27 parameter rows (rows 4-30)
    for i = 1:n
        rr = 3+i;
        sh.Range(['A' num2str(rr)]).Value = param{i};
        sh.Range(['B' num2str(rr)]).Value = bulkR(i);
        sh.Range(['C' num2str(rr)]).Value = foldR(i);
        sh.Range(['D' num2str(rr)]).Value = ESSr(i);
        sh.Range(['E' num2str(rr)]).Value = ESSt(i);
    end
    sh.Range(sprintf('B4:C%d',3+n)).NumberFormat = '0.000';
    sh.Range(sprintf('D4:E%d',3+n)).NumberFormat = '0.000';

    % three-line rules (same as Table S2)
    sh.Range('A2:E2').Borders.Item(8).LineStyle = 1;
    sh.Range('A2:E2').Borders.Item(8).Weight = 4;
    sh.Range('A3:E3').Borders.Item(9).LineStyle = 1;
    sh.Range('A3:E3').Borders.Item(9).Weight = 2;
    sh.Range(sprintf('A%d:E%d',3+n,3+n)).Borders.Item(9).LineStyle = 1;
    sh.Range(sprintf('A%d:E%d',3+n,3+n)).Borders.Item(9).Weight = 4;

    % column widths / page setup
    widths = [16 24 12 14 14];
    for k = 1:numel(widths)
        sh.Range([colchar(k) ':' colchar(k)]).ColumnWidth = widths(k);
    end
    sh.PageSetup.Orientation = 2;
    sh.PageSetup.Zoom = false;
    sh.PageSetup.FitToPagesWide = 1;
    sh.PageSetup.FitToPagesTall = false;

    % note row
    noteRow = 5+n;
    sh.Range(['A' num2str(noteRow)]).Value = ...
        'R-hat = rank-normalized split R-hat and folded R-hat (Vehtari et al., 2021). The selected configuration is generalized normal with group heteroscedastic variance (seed 7123); w1-w9, c1-c9 and tau1-tau9 denote the 27 model parameters.';
    sh.Range(sprintf('A%d:E%d',noteRow,noteRow)).Merge();
    sh.Range(['A' num2str(noteRow)]).WrapText = true;
    sh.Rows.Item(noteRow).RowHeight = 30;

    wb.SaveAs(xlsx,51);
    wb.Close(false);
    xls.Quit();
    delete(xls);
    fprintf('written: %s  (%d parameter rows)\n', xlsx, n);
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

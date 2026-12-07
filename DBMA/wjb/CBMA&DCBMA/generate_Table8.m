function generate_Table8()
% GENERATE_TABLE8  Build Table 8: forecast evaluation metrics of CBMA and
%   DCBMA models in the operational and testing periods (Wangjiaba interval
%   basin). Layout follows Table 6/Table 7: merged title, two-level header,
%   three-line rules, Times New Roman 10, three decimals.
%
%   Source : <CBMA&DCBMA>/COPBMA_t_copula_results.mat  -> period_metrics (CBMA)
%            <CBMA&DCBMA>/DCBMA_lamda01.mat           -> period_metricsDBMA (DCBMA)
%   NOTE: KGE is the yearly-averaged value (recalc_kge_cbma, 2026-11-29),
%         the same aggregation convention as NSE / REP / REV in the manuscript.
%         CBMA values are read from COPBMA_t_copula_results.mat because the
%         baseline table stored in DCBMA_lamda01.mat still holds the old
%         whole-series KGE.
%
%   Output : <CBMA&DCBMA>/Table8.xlsx
%   Run:  cd wjb/CBMA&DCBMA; generate_Table8

HERE = fileparts(mfilename('fullpath'));
fc   = fullfile(HERE,'COPBMA_t_copula_results.mat');
fd   = fullfile(HERE,'DCBMA_lamda01.mat');
if ~exist(fc,'file') || ~exist(fd,'file')
    error('Table8: cannot find CBMA/DCBMA result mats in %s', HERE);
end

c = load(fc);   % CBMA
d = load(fd);   % DCBMA
pmC = c.period_metrics;       % columns: Metrics, Operating, Testing
pmD = d.period_metricsDBMA;

% metric order as in Table 7
order = {'NSE','KGE','QS','LS','SS','CRPS','CRC','R1'};
label = {'NSE','KGE','QS','LS','SS','CRPS','CRC','R1'};
n = numel(order);
V = nan(n,4);   % [CBMA op, DCBMA op, CBMA te, DCBMA te]
for k = 1:n
    iC = find(strcmp(pmC.Metrics,order{k}),1);
    iD = find(strcmp(pmD.Metrics,order{k}),1);
    if isempty(iC) || isempty(iD), error('Table8: metric %s missing',order{k}); end
    V(k,:) = [pmC.Operating(iC) pmD.Operating(iD) pmC.Testing(iC) pmD.Testing(iD)];
end
fprintf('Table8 values (op: CBMA/DCBMA; te: CBMA/DCBMA):\n');
for k = 1:n
    fprintf('  %-5s  %9.5f %9.5f %9.5f %9.5f\n',order{k},V(k,:));
end

% --- Excel export ---------------------------------------------------------
xlsx = fullfile(HERE,'Table8.xlsx');
try
    if exist(xlsx,'file')
        try
            fid = fopen(xlsx,'r+'); fclose(fid);
        catch
            xlsx = fullfile(HERE,'Table8_new.xlsx');
        end
        if exist(xlsx,'file'), delete(xlsx); end
    end
    xls = actxserver('Excel.Application');
    xls.Visible = false;
    xls.DisplayAlerts = false;
    wb = xls.Workbooks.Add();
    while wb.Worksheets.Count > 1, wb.Worksheets.Item(wb.Worksheets.Count).Delete(); end

    sh = wb.Worksheets.Item(1);
    sh.Name = 'Table 8';
    sh.Cells.Font.Name = 'Times New Roman';
    sh.Cells.Font.Size = 10;
    sh.Cells.HorizontalAlignment = -4108;
    sh.Cells.VerticalAlignment   = -4108;

    % title row 1, merged A1:E1
    sh.Range('A1:E1').Merge();
    sh.Range('A1').Value = 'Table 8. Performance metrics of CBMA and DCBMA models in Wangjiaba interval basin.';
    sh.Range('A1').WrapText = true;
    sh.Rows.Item(1).RowHeight = 30;

    % two-level header: rows 2-3
    sh.Range('A2:A3').Merge();
    sh.Range('A2').Value = 'Metrics';
    sh.Range('B2:C2').Merge();
    sh.Range('B2').Value = 'Operational period';
    sh.Range('D2:E2').Merge();
    sh.Range('D2').Value = 'Testing period';
    sh.Range('B3').Value = 'CBMA';
    sh.Range('C3').Value = 'DCBMA';
    sh.Range('D3').Value = 'CBMA';
    sh.Range('E3').Value = 'DCBMA';

    % body rows 4 : 3+n
    for k = 1:n
        rr = 3+k;
        sh.Range(['A' num2str(rr)]).Value = label{k};
        sh.Range(['B' num2str(rr)]).Value = V(k,1);
        sh.Range(['C' num2str(rr)]).Value = V(k,2);
        sh.Range(['D' num2str(rr)]).Value = V(k,3);
        sh.Range(['E' num2str(rr)]).Value = V(k,4);
    end
    sh.Range(sprintf('B4:E%d',3+n)).NumberFormat = '0.000';

    % three-line rules
    sh.Range('A2:E2').Borders.Item(8).LineStyle = 1;   % top
    sh.Range('A2:E2').Borders.Item(8).Weight = 4;
    sh.Range('A3:E3').Borders.Item(9).LineStyle = 1;   % mid
    sh.Range('A3:E3').Borders.Item(9).Weight = 2;
    sh.Range(sprintf('A%d:E%d',3+n,3+n)).Borders.Item(9).LineStyle = 1;  % bottom
    sh.Range(sprintf('A%d:E%d',3+n,3+n)).Borders.Item(9).Weight = 4;

    % column widths / page setup
    widths = [12 18 18 18 18];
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
        ['KGE is computed as the arithmetic mean of yearly KGE values, consistent with the ' ...
         'aggregation convention for NSE, REP and REV in this study. CBMA and DCBMA use the ' ...
         'generalized-normal marginal distribution and the t copula; DCBMA uses lambda = 0.1 and delta = 0.5.'];
    sh.Range(sprintf('A%d:E%d',noteRow,noteRow)).Merge();
    sh.Range(['A' num2str(noteRow)]).WrapText = true;
    sh.Rows.Item(noteRow).RowHeight = 40;

    wb.SaveAs(xlsx,51);
    wb.Close(false);
    xls.Quit();
    delete(xls);
    fprintf('written: %s\n', xlsx);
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

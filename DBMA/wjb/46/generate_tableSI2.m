function generate_tableSI2()
% GENERATE_TABLESI2  Format Table SI2 from the extracted data CSV.
%
%   Table SI2 (supporting information) = testing-period performance of BMA
%   and DBMA across four random seeds and the main seed, for the ten metrics
%   of Tables 4 and 6 (NSE, KGE, REP, REV, R1, QS, LS, SS, CRPS, CRC).
%
%   Data are read from TableSI2_data.csv, produced independently by
%   extract_tableSI2_data.m.  No model or MCMC calculation is repeated.
%   Output: <wjb>/46/TableSI2.xlsx
%
%   Run:  cd wjb/46; extract_tableSI2_data; generate_tableSI2

HERE = fileparts(mfilename('fullpath'));
csv  = fullfile(HERE,'TableSI2_data.csv');
if ~exist(csv,'file'), error('TableSI2: run extract_tableSI2_data first'); end
A = readmatrix(csv);                    % 2*nMet rows x 7 numeric columns
nRow = size(A,1);
metLab = {'NSE','KGE','REP (%)','REV (%)', ...
          ['R' char(8321)],'QS','LS','SS','CRPS','CRC'};
methods = {'BMA','DBMA'};

xlsx = fullfile(HERE,'TableSI2.xlsx');
if exist(xlsx,'file'), delete(xlsx); end
try
    xls = actxserver('Excel.Application');
    xls.Visible = false;
    xls.DisplayAlerts = false;
    wb = xls.Workbooks.Add();
    while wb.Worksheets.Count > 1
        wb.Worksheets.Item(wb.Worksheets.Count).Delete();
    end
    sh = wb.Worksheets.Item(1);
    sh.Name = 'Table SI2';
    sh.Cells.Font.Name = 'Times New Roman';
    sh.Cells.Font.Size = 10;
    sh.Cells.HorizontalAlignment = -4108;
    sh.Cells.VerticalAlignment   = -4108;

    titleTxt = ['Table SI2  Testing-period performance of BMA and DBMA across four ' ...
                'random seeds and the main seed'];
    sh.Range('A1').Value = titleTxt;
    lastCol = 'H';
    sh.Range(['A1:' lastCol '1']).Merge();
    sh.Range('A1').WrapText = true;
    sh.Rows.Item(1).RowHeight = 30;

    blk = cell(nRow+1,8);
    hdr8 = {'Evaluation metric','Method','Seed 1','Seed 2','Seed 3','Seed 4', ...
            ['Mean ' char(177) ' standard deviation'],'Main seed'};
    for c = 1:8, blk{1,c} = hdr8{c}; end
    for r = 1:nRow
        m = floor((r-1)/2)+1;
        p = mod(r-1,2)+1;
        blk{r+1,1} = metLab{m};
        blk{r+1,2} = methods{p};
        for c = 3:6
            blk{r+1,c} = A(r,c-2);
        end
        blk{r+1,7} = sprintf(['%.3f ' char(177) ' %.3f'],A(r,5),A(r,6));
        blk{r+1,8} = A(r,7);
    end
    sh.Range(sprintf('A2:H%d',size(blk,1))).Value = blk;

    botHdr = 'A2:H2';
    sh.Range(botHdr).Borders.Item(8).LineStyle = 1;
    sh.Range(botHdr).Borders.Item(8).Weight = 4;
    sh.Range(botHdr).Borders.Item(9).LineStyle = 1;
    sh.Range(botHdr).Borders.Item(9).Weight = 2;
    last = size(blk,1);
    sh.Range(sprintf('A%d:H%d',last,last)).Borders.Item(9).LineStyle = 1;
    sh.Range(sprintf('A%d:H%d',last,last)).Borders.Item(9).Weight = 4;

    for c = [3 4 5 6 8]
        sh.Range(sprintf('%s3:%s%d',colchar(c),colchar(c),last)).NumberFormat = '0.000';
    end
    sh.Range('A3:B3').HorizontalAlignment = -4131;

    widths = [20 10 12 12 12 12 26 14];
    for k = 1:numel(widths)
        sh.Range([colchar(k) ':' colchar(k)]).ColumnWidth = widths(k);
    end
    sh.PageSetup.Orientation = 2;
    sh.PageSetup.Zoom = false;
    sh.PageSetup.FitToPagesWide = 1;
    sh.PageSetup.FitToPagesTall = false;

    wb.SaveAs(xlsx,51);
    wb.Close(false);
    xls.Quit();
    delete(xls);
    fprintf('written: %s\n',xlsx);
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

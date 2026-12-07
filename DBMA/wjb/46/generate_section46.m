function generate_section46()
% GENERATE_SECTION46  Build the tables and figures used in Section 4.6
%   (four-seed robustness + operational/testing period interchange).
%
%   All inputs are read from  <wjb>/GNV4 SEED A4  and all outputs are
%   written into this folder (wjb/46).  No source data or result files are
%   modified.
%
%   Outputs
%     Section46_tables.xlsx          sheet1 FourSeeds / sheet2 PeriodSwap
%                                    sheet3 FlowRegime
%     FigureS46a_seeds.fig / .jpg    four-seed grouped bars
%     FigureS46b_swap.fig / .jpg     period-interchange grouped bars
%
%   Run:  cd wjb/46; generate_section46

HERE = fileparts(mfilename('fullpath'));      % .../wjb/46
WJB  = fileparts(HERE);                       % .../wjb
A4   = fullfile(WJB,'GNV4 SEED A4');
OUT  = HERE;

seedList = { ...
    '354317','seed1'; ...
    '129622','seed2'; ...
    '151438','seed3'; ...
    '631669','seed4'};
nSeed = size(seedList,1);

%% ---------- read four-seed testing-period metrics ----------
% columns of interest (name, csv column)
metNames = {'NSE','KGE','CRPS','CRC','Width','REP','REV'};
metCols  = {'NSE','KGE','mCRPS','CRC','spread1','REP_abs','REV_abs'};
metDir   = {'up','up','up','up','down','down','down'};
nMet = numel(metNames);

B = zeros(nSeed,nMet);   % BMA  testing
D = zeros(nSeed,nMet);   % DBMA testing
for s = 1:nSeed
    f = fullfile(A4,seedList{s,2},sprintf('results_summary_s%s.csv',seedList{s,1}));
    r = readtable(f);
    ib = find(strcmp(r.Row,'BMA_te'));
    id = find(strcmp(r.Row,'DBMA_te'));
    for m = 1:nMet
        B(s,m) = r.(metCols{m})(ib);
        D(s,m) = r.(metCols{m})(id);
    end
end

%% ---------- read swapped-period metrics (test2) ----------
TZ = readtable(fullfile(A4,'comparison_4seeds_test2.csv'));
% original operational (2005-2007) from each seed's results_summary
Bop = zeros(nSeed,nMet);  Dop = zeros(nSeed,nMet);
Bte = zeros(nSeed,nMet);  Dte = zeros(nSeed,nMet);   % original testing (2008-2010)
for s = 1:nSeed
    f = fullfile(A4,seedList{s,2},sprintf('results_summary_s%s.csv',seedList{s,1}));
    r = readtable(f);
    ibo=find(strcmp(r.Row,'BMA_op')); ido=find(strcmp(r.Row,'DBMA_op'));
    ibt=find(strcmp(r.Row,'BMA_te')); idt=find(strcmp(r.Row,'DBMA_te'));
    for m=1:nMet
        Bop(s,m)=r.(metCols{m})(ibo); Dop(s,m)=r.(metCols{m})(ido);
        Bte(s,m)=r.(metCols{m})(ibt); Dte(s,m)=r.(metCols{m})(idt);
    end
end
% swapped: op2 = 2008-2010 (was testing), te2 = 2005-2007 (was operational)
Bop2=zeros(nSeed,nMet); Dop2=zeros(nSeed,nMet);   % 2008-2010 as operational
Bte2=zeros(nSeed,nMet); Dte2=zeros(nSeed,nMet);   % 2005-2007 as testing
for s=1:nSeed
    for m=1:nMet
        c=metCols{m};
        Bop2(s,m)=TZ.(c)(strcmp(TZ.folder,seedList{s,2}) & strcmp(TZ.model,'BMA')  & strcmp(TZ.period,'op2'));
        Dop2(s,m)=TZ.(c)(strcmp(TZ.folder,seedList{s,2}) & strcmp(TZ.model,'DBMA') & strcmp(TZ.period,'op2'));
        Bte2(s,m)=TZ.(c)(strcmp(TZ.folder,seedList{s,2}) & strcmp(TZ.model,'BMA')  & strcmp(TZ.period,'te2'));
        Dte2(s,m)=TZ.(c)(strcmp(TZ.folder,seedList{s,2}) & strcmp(TZ.model,'DBMA') & strcmp(TZ.period,'te2'));
    end
end

%% ---------- flow-regime statistics for the two periods ----------
S = load(fullfile(A4,'dataQwjb.txt'));
idx = 5480:7670;
E = S(idx,:); Q = E(:,10); YY = E(:,11);
dt = datetime(1990,1,1) + days(idx'-1);
mOp = YY<2008; mTe = YY>=2008;
flow = {@(m) flowstats(Q(m),dt(m))};
fOp = flowstats(Q(mOp),dt(mOp));
fTe = flowstats(Q(mTe),dt(mTe));

%% ---------- write Excel workbook ----------
xlsx = fullfile(OUT,'Section46_tables.xlsx');
if exist(xlsx,'file'), delete(xlsx); end
try
    xls = actxserver('Excel.Application');
    xls.Visible = false;
    xls.DisplayAlerts = false;
    wb = xls.Workbooks.Add();
    while wb.Worksheets.Count < 3
        wb.Worksheets.Add([],wb.Worksheets.Item(wb.Worksheets.Count));
    end
    sh1 = wb.Worksheets.Item(1); sh1.Name = 'FourSeeds';
    sh2 = wb.Worksheets.Item(2); sh2.Name = 'PeriodSwap';
    sh3 = wb.Worksheets.Item(3); sh3.Name = 'FlowRegime';

    write_fourseeds(sh1,metNames,metDir,seedList,B,D);
    write_periodswap(sh2,metNames,metDir,Bop,Dop,Bte,Dte,Bte2,Dte2,Bop2,Dop2);
    write_flowregime(sh3,fOp,fTe);

    wb.SaveAs(xlsx);
    wb.Close(false);
    xls.Quit();
    delete(xls);
    fprintf('written: %s\n',xlsx);
catch ME
    fprintf('Excel export failed: %s | %s\n',ME.message,ME.identifier);
    for ii=1:numel(ME.stack), fprintf('  at %s line %d\n',ME.stack(ii).name,ME.stack(ii).line); end
    try, wb.Close(false); xls.Quit(); delete(xls); catch, end
end

%% ---------- figures ----------
% FigureS46a (four-seed grouped bars) removed on 2026-11-30: the four-seed
% results are now presented in full in Table SI2 (extract_tableSI2_data.m + generate_tableSI2.m), so no
% separate grouped-bar figure is produced.
% plot_fourseeds(metNames,metDir,seedList,B,D,OUT);
plot_periodswap(metNames,metDir,[Bop Bte],[Dop Dte],[Bte2 Bop2],[Dte2 Dop2],OUT);

fprintf('Section 4.6 outputs done in %s\n',OUT);
end

% ========================================================================= %
function f = flowstats(q,d)
f.n      = numel(q);
f.mean   = mean(q);
f.median = median(q);
f.std    = std(q);
f.max    = max(q);
f.q95    = prctile(q,95);
isFlood  = month(d)>=7 & month(d)<=9;
f.fldmean= mean(q(isFlood));
f.d2000  = sum(q>2000);
f.d3000  = sum(q>3000);
% independent high-flow events (>2500)
v = q>2500; run=0; cnt=0;
for i=1:numel(v)
    if v(i), run=run+1; else, if run>0, cnt=cnt+1; end; run=0; end
end
if run>0, cnt=cnt+1; end
f.peaks  = cnt;
end

% ========================================================================= %
function write_fourseeds(sh,metNames,metDir,seedList,B,D)
titleTxt = 'Table 4.6.1  Testing-period performance across four random seeds';
hdr = [{'Metric','Method'},seedList(:,2)',{['Mean ' char(177) ' SD']}];
nrow = 2*numel(metNames);
data = cell(nrow,numel(hdr));
for m=1:numel(metNames)
    r1=2*(m-1)+1; r2=r1+1;
    data{r1,1}=metNames{m}; data{r2,1}='';
    data{r1,2}='BMA';       data{r2,2}='DBMA';
    for s=1:size(B,1)
        data{r1,2+s}=B(s,m); data{r2,2+s}=D(s,m);
    end
    data{r1,end}=sprintf(['%.4g ' char(177) ' %.4g'],mean(B(:,m)),std(B(:,m)));
    data{r2,end}=sprintf(['%.4g ' char(177) ' %.4g'],mean(D(:,m)),std(D(:,m)));
end
write_table(sh,titleTxt,hdr,data,[1.4 1.6 2 2 2 2 3.4]);
% direction note
sh.Range(sprintf('A%d',size(data,1)+4)).Value = ...
    'Preferred direction: NSE/KGE/CRPS/CRC higher is better; Width/REP/REV lower is better.';
end

% ========================================================================= %
function write_periodswap(sh,metNames,metDir,Bop,Dop,Bte,Dte,Bte2,Dte2,Bop2,Dop2)
titleTxt = 'Table 4.6.2  Performance before and after swapping the operational/testing roles (four-seed mean)';
hdr = {'Data segment','Metric','Method','Original role','Swapped role','\Delta (swap-orig)'};
rows = {};
for m=1:numel(metNames)
    % segment 2005-2007: original = operational, swapped = testing2
    rows(end+1,:)={'2005-2007',metNames{m},'BMA', mean(Bop(:,m)), mean(Bte2(:,m)), mean(Bte2(:,m))-mean(Bop(:,m))};
    rows(end+1,:)={'2005-2007',metNames{m},'DBMA',mean(Dop(:,m)), mean(Dte2(:,m)), mean(Dte2(:,m))-mean(Dop(:,m))};
    % segment 2008-2010: original = testing, swapped = operational2
    rows(end+1,:)={'2008-2010',metNames{m},'BMA', mean(Bte(:,m)), mean(Bop2(:,m)), mean(Bop2(:,m))-mean(Bte(:,m))};
    rows(end+1,:)={'2008-2010',metNames{m},'DBMA',mean(Dte(:,m)), mean(Dop2(:,m)), mean(Dop2(:,m))-mean(Dte(:,m))};
end
write_table(sh,titleTxt,hdr,rows,[2 2 2 3 3 3]);
sh.Range(sprintf('A%d',size(rows,1)+4)).Value = ...
    'Same data segment retains its accuracy after role swap: accuracy follows the data, not the period label.';
end

% ========================================================================= %
function write_flowregime(sh,fOp,fTe)
titleTxt = 'Table 4.6.3  Streamflow regime of the two evaluation periods';
hdr = {'Period','Days (d)','Mean (m3/s)','Median (m3/s)','SD (m3/s)','Max (m3/s)','Q95 (m3/s)', ...
       'Jul-Sep mean (m3/s)','Days >2000','Days >3000','Peak events (>2500)'};
r1={'2005-2007 (operational)',fOp.n,fOp.mean,fOp.median,fOp.std,fOp.max,fOp.q95,fOp.fldmean,fOp.d2000,fOp.d3000,fOp.peaks};
r2={'2008-2010 (testing)',    fTe.n,fTe.mean,fTe.median,fTe.std,fTe.max,fTe.q95,fTe.fldmean,fTe.d2000,fTe.d3000,fTe.peaks};
write_table(sh,titleTxt,hdr,[r1;r2],[2 repmat(3,1,10)]);
end

% ========================================================================= %
function write_table(sh,titleTxt,hdr,data,widths)
% three-line paper table, Times New Roman
nR = size(data,1)+1;
sh.Cells.Clear();
sh.Cells.Font.Name = 'Times New Roman';
sh.Cells.Font.Size = 10;
sh.Cells.HorizontalAlignment = -4108;
sh.Cells.VerticalAlignment = -4108;
% title
sh.Range('A1').Value = titleTxt;
sh.Range(sprintf('A1:%s1',colchar(numel(hdr)))).Merge();
sh.Range('A1').Font.Bold = false;
sh.Range('A1').WrapText = true;
sh.Range('A1').VerticalAlignment = -4108;
sh.Rows(1).RowHeight = 30;
% Build one cell block (header + data) and assign in a single Range write.
% Writing char scalars one-by-one via Cells.Item broadcasts chars across
% columns; assigning a cell array to Range.Value maps 1 cell -> 1 cell.
nc = numel(hdr);
blk = cell(size(data,1)+1, nc);
blk(1,:) = hdr;
for r=1:size(data,1)
    for c=1:nc
        v=data{r,c};
        if ischar(v)
            blk(r+1,c) = {v};
        elseif isnumeric(v)
            blk(r+1,c) = {v};
        else
            blk(r+1,c) = {''};
        end
    end
end
sh.Range(sprintf('A2:%s%d',colchar(nc),nR+1)).Value = blk;
% numeric format for numeric cells only
for r=1:size(data,1)
    for c=1:nc
        if isnumeric(data{r,c})
            sh.Cells.Item(2+r,c).NumberFormat = '0.0000';
        end
    end
end
lastRange = sprintf('A2:%s%d',colchar(numel(hdr)),nR+1);
sh.Range(lastRange).WrapText = true;
% borders: top of header, bottom of header, bottom of table
sh.Range(sprintf('A2:%s2',colchar(numel(hdr)))).Borders.Item(8).LineStyle = 1;
sh.Range(sprintf('A2:%s2',colchar(numel(hdr)))).Borders.Item(8).Weight = 4;
sh.Range(sprintf('A2:%s2',colchar(numel(hdr)))).Borders.Item(9).LineStyle = 1;
sh.Range(sprintf('A2:%s2',colchar(numel(hdr)))).Borders.Item(9).Weight = 2;
sh.Range(sprintf('A%d:%s%d',nR+1,colchar(numel(hdr)),nR+1)).Borders.Item(9).LineStyle = 1;
sh.Range(sprintf('A%d:%s%d',nR+1,colchar(numel(hdr)),nR+1)).Borders.Item(9).Weight = 4;
% widths
for k=1:numel(widths)
    sh.Range([colchar(k) ':' colchar(k)]).ColumnWidth = widths(k);
end
sh.PageSetup.Orientation = 2;
sh.PageSetup.Zoom = false;
sh.PageSetup.FitToPagesWide = 1;
sh.PageSetup.FitToPagesTall = false;
end

% ========================================================================= %
function plot_fourseeds(metNames,metDir,seedList,B,D,OUT)
set(0,'DefaultAxesFontName','Times New Roman');
set(0,'DefaultTextFontName','Times New Roman');
f = figure('Color','w','Units','centimeters','Position',[2 2 18 12]);
sel = [1 3 4 2];   % NSE, CRPS, CRC, KGE
for k=1:4
    m=sel(k); ax=subplot(2,2,k);
    if k==1, ax1=ax; end
    b=bar([B(:,m) D(:,m)],'grouped');
    b(1).FaceColor=[0.35 0.55 0.85]; b(1).EdgeColor='k';
    b(2).FaceColor=[0.90 0.45 0.35]; b(2).EdgeColor='k';
    set(ax,'XTickLabel',seedList(:,2),'FontSize',9);
    ylabel(metNames{m},'FontSize',10);
    xlabel('Random seed','FontSize',9);
    grid on;
    title(sprintf('(%c) %s',char(96+k),metNames{m}),'FontSize',10);
end
lg = legend(ax1,'BMA','DBMA','FontSize',9,'Orientation','horizontal');
lg.Location = 'none';
lg.Position = [0.40 0.94 0.20 0.05];   % top center, outside panels
set(f,'Color','w');
saveas(f,fullfile(OUT,'FigureS46a_seeds.fig'));
print(f,fullfile(OUT,'FigureS46a_seeds.jpg'),'-djpeg','-r600');
close(f);
end

% ========================================================================= %
function plot_periodswap(metNames,metDir,Borig,Dorig,Bswap,Dswap,OUT)
set(0,'DefaultAxesFontName','Times New Roman');
set(0,'DefaultTextFontName','Times New Roman');
f = figure('Color','w','Units','centimeters','Position',[2 2 18 10]);
sel = [1 4 3];   % NSE, CRC, CRPS
lbl = {'2005-2007','2005-2007','2008-2010','2008-2010'};
subLbl = {'2005-07\norig','2005-07\nswap','2008-10\norig','2008-10\nswap'};
for k=1:3
    m=sel(k); ax=subplot(1,3,k);
    if k==1, ax1=ax; end
    bm = [Borig(:,m)'; Bswap(:,m)'];   % 2x4? build 4 groups, 2 series
    bma = [Borig(1,m) Bswap(1,m) Borig(1,m) Bswap(1,m)];
    % use four-seed means per group
    bma = [mean(Borig(:,m)) mean(Bswap(:,m)) mean(Borig(:,m)) mean(Bswap(:,m))];
    dma = [mean(Dorig(:,m)) mean(Dswap(:,m)) mean(Dorig(:,m)) mean(Dswap(:,m))];
    b=bar([bma;dma]','grouped');
    b(1).FaceColor=[0.35 0.55 0.85]; b(1).EdgeColor='k';
    b(2).FaceColor=[0.90 0.45 0.35]; b(2).EdgeColor='k';
    set(ax,'XTick',1:4,'XTickLabel',subLbl,'FontSize',9);
    ylabel(metNames{m},'FontSize',10);
    grid on;
    title(sprintf('(%c) %s',char(96+k),metNames{m}),'FontSize',10);
end
lg = legend(ax1,'BMA','DBMA','FontSize',9,'Orientation','horizontal');
lg.Location = 'none';
lg.Position = [0.40 0.95 0.20 0.05];   % top center, outside panels
set(f,'Color','w');
saveas(f,fullfile(OUT,'FigureS46b_swap.fig'));
print(f,fullfile(OUT,'FigureS46b_swap.jpg'),'-djpeg','-r600');
close(f);
end

% ========================================================================= %
function s = colchar(n)
s='';
while n>0
    r=mod(n-1,26); s=[char(65+r) s]; n=floor((n-1)/26);
end
end

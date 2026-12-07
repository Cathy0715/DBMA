function generate_figure15()
% GENERATE_FIGURE15  Self-contained script for Fig. 15 (period interchange).
%
%   FIGURE NAME: Performance of BMA and DBMA for the two data segments
%   before and after interchanging their operational/testing roles
%   (annotated values are mean +/- standard deviation).
%
%   Layout follows Fig. 14: one panel per evaluation metric (10 metrics),
%   Times New Roman, squares / crosses, mean +/- standard deviation
%   annotated above each group, three decimal places.  Here the two x-axis
%   categories are the two data segments (2005-2007 and 2008-2010), and
%   within each category the points before and after the role interchange
%   are plotted together, distinguished by marker:
%       square       = original role
%       cross        = swapped role
%   Blue = BMA, red = DBMA; the main seed is drawn in GREEN markers of a
%   single shared green (square = original role, cross = swapped role),
%   sharing one column slightly to the right of the four-seed column.
%   No seed identifier is printed.
%
%   Data mapping (four study seeds; the main seed has swapped runs too):
%     2005-2007 : original = operational (..._op in results_summary_s*.csv)
%                 swapped  = testing 2   (period te2 in comparison_4seeds_test2.csv)
%     2008-2010 : original = testing     (..._te in results_summary_s*.csv)
%                 swapped  = operational 2 (period op2 in comparison_4seeds_test2.csv)
%
%   Data extraction and plotting are both performed here from saved CSV
%   files; no model or MCMC calculation is repeated.
%
%   Run:  cd wjb/46; generate_figure15
%   Out:  Figure15.fig / Figure15.jpg  (in the same folder)

HERE = fileparts(mfilename('fullpath'));       % .../wjb/46
WJB  = fileparts(HERE);                        % .../wjb
A4   = fullfile(WJB,'GNV4 SEED A4');

% Seed identifiers are used ONLY to locate the CSV files; never displayed.
seedDir  = {'seed1','seed2','seed3','seed4'};
seedFile = {'results_summary_s354317.csv','results_summary_s129622.csv', ...
            'results_summary_s151438.csv','results_summary_s631669.csv'};
nSeed = numel(seedDir);

% Same ten metrics and order as Fig. 14 / Table SI2
metCols = {'NSE','KGE','REP_abs','REV_abs', ...
           'mRLBL_anal','mQS','mLS','mSS','mCRPS','CRC'};
metLab  = {'NSE','KGE','REP (%)','REV (%)', ...
           ['R' char(8321)],'QS','LS','SS','CRPS','CRC'};
nMet = numel(metCols);
methods = {'BMA','DBMA'};

% Vseg(m,p,g,r,s): metric m, method p, data segment g (1=2005-2007,
% 2=2008-2010), role r (1=original, 2=swapped), seed s
Vseg = zeros(nMet,2,2,2,nSeed);
TZ = readtable(fullfile(A4,'comparison_4seeds_test2.csv'), ...
               'Delimiter',',','VariableNamingRule','preserve');

for s = 1:nSeed
    % ---- original roles, from each seed's results_summary ----
    f = fullfile(A4,seedDir{s},seedFile{s});
    if ~exist(f,'file'), error('Fig15: missing %s',f); end
    r = readtable(f,'Delimiter',',','VariableNamingRule','preserve');
    for p = 1:2
        iOp = find(strcmp(r.Row,[methods{p} '_op']),1);
        iTe = find(strcmp(r.Row,[methods{p} '_te']),1);
        if isempty(iOp)||isempty(iTe), error('Fig15: missing original row in %s',f); end
        for m = 1:nMet
            Vseg(m,p,1,1,s) = r.(metCols{m})(iOp);   % 2005-2007, original = operational
            Vseg(m,p,2,1,s) = r.(metCols{m})(iTe);   % 2008-2010, original = testing
        end
    end
    % ---- swapped roles, from comparison_4seeds_test2.csv ----
    for p = 1:2
        iTe2 = find(strcmp(TZ.folder,seedDir{s}) & ...
                    strcmp(TZ.model,methods{p}) & strcmp(TZ.period,'te2'),1);
        iOp2 = find(strcmp(TZ.folder,seedDir{s}) & ...
                    strcmp(TZ.model,methods{p}) & strcmp(TZ.period,'op2'),1);
        if isempty(iTe2)||isempty(iOp2), error('Fig15: missing swapped row for %s %s',seedDir{s},methods{p}); end
        for m = 1:nMet
            Vseg(m,p,1,2,s) = TZ.(metCols{m})(iTe2); % 2005-2007, swapped = testing 2
            Vseg(m,p,2,2,s) = TZ.(metCols{m})(iOp2); % 2008-2010, swapped = operational 2
        end
    end
end

% ---- main seed (s7123): original roles (op/te) ----
% Vmain(m,p,g): metric m, method p, segment g (1=2005-2007 op, 2=2008-2010 te)
Vmain = nan(nMet,2,2);
fMain = fullfile(WJB,'results_summary_wjb_s7123.csv');
if exist(fMain,'file')
    rm = readtable(fMain,'Delimiter',',','VariableNamingRule','preserve');
    for p = 1:2
        iOp = find(strcmp(rm.Row,[methods{p} '_op']),1);
        iTe = find(strcmp(rm.Row,[methods{p} '_te']),1);
        for m = 1:nMet
            if ~isempty(iOp), Vmain(m,p,1) = rm.(metCols{m})(iOp); end
            if ~isempty(iTe), Vmain(m,p,2) = rm.(metCols{m})(iTe); end
        end
    end
end

% ---- main seed (s7123): swapped roles (te2/op2) from TEST2 ----
% 2005-2007 segment: original=op,  swapped=te2
% 2008-2010 segment: original=te,  swapped=op2
VmainSwap = nan(nMet,2,2);
fMainSwap = fullfile(HERE,'TEST2','results_summary_test2_s7123.csv');
if exist(fMainSwap,'file')
    rms = readtable(fMainSwap,'Delimiter',',','VariableNamingRule','preserve');
    for p = 1:2
        iTe2 = find(strcmp(rms.model,methods{p}) & strcmp(rms.period,'te2'),1);
        iOp2 = find(strcmp(rms.model,methods{p}) & strcmp(rms.period,'op2'),1);
        for m = 1:nMet
            if ~isempty(iTe2), VmainSwap(m,p,1) = rms.(metCols{m})(iTe2); end
            if ~isempty(iOp2), VmainSwap(m,p,2) = rms.(metCols{m})(iOp2); end
        end
    end
end

%% ---------- plot ----------
set(0,'DefaultAxesFontName','Times New Roman');
set(0,'DefaultTextFontName','Times New Roman');
f = figure('Color','w','Units','centimeters','Position',[2 2 28 36]);
cB = [0.20 0.45 0.80];   % BMA blue
cD = [0.86 0.25 0.20];   % DBMA red
cM  = [0.25 0.65 0.30];   % main seed green (square), same green as cross
cMd = [0.25 0.65 0.30];   % main seed green (cross), same green as square

for m = 1:nMet
    ax = subplot(5,2,m);
    hold(ax,'on');
    valsAll = reshape(Vseg(m,:,:,:,:),1,[]);
    ymin = min(valsAll); ymax = max(valsAll);
    span = ymax-ymin; if span==0, span=max(abs(ymax),1)*0.02; end
    ylim(ax,[ymin-0.12*span, ymax+0.85*span]);
    set(ax,'XTick',[1 2],'XTickLabel',{'2005-2007','2008-2010'},'XLim',[0.45 2.55]);

    for g = 1:2          % two data segments on the x-axis
        xc = g;
        for p = 1:2      % BMA / DBMA, slightly separated around segment tick
            if p==1, x0 = xc-0.24; col = cB; else, x0 = xc+0.24; col = cD; end
            mu = zeros(1,2); sd = zeros(1,2);
            for r = 1:2  % original / swapped, same category, different markers
                v = reshape(Vseg(m,p,g,r,:),1,[]);
                if r==1
                    hSc = scatter(ax, x0*ones(1,nSeed), v, 50, col, 's', ...
                            'MarkerEdgeColor',col,'LineWidth',0.9);
                else
                    hSc = scatter(ax, x0*ones(1,nSeed), v, 55, col, 'x', ...
                            'MarkerEdgeColor',col,'LineWidth',1.2);
                end
                mu(r) = mean(v); sd(r) = std(v,0,2);
                if m==1 && g==1
                    if p==1 && r==1, hB1 = hSc; end
                    if p==1 && r==2, hB2 = hSc; end
                    if p==2 && r==1, hD1 = hSc; end
                    if p==2 && r==2, hD2 = hSc; end
                end
            end
            % Main seed: green SQUARE = original role, green CROSS =
            % swapped role, in the SAME green.  Both share the SAME column
            % (slightly to the right of the four-seed column) so the two
            % green markers line up vertically; their y-values differ per
            % role so they remain distinguishable.
            xMain = x0 + 0.06;
            if ~isnan(Vmain(m,p,g))
                hMs = scatter(ax, xMain, Vmain(m,p,g), 50, cM, 's', ...
                        'MarkerEdgeColor',cM,'LineWidth',1.0);
                if m==1 && g==1 && p==1, hM = hMs; end
            end
            if ~isnan(VmainSwap(m,p,g))
                hMss = scatter(ax, xMain, VmainSwap(m,p,g), 55, cMd, 'x', ...
                        'MarkerEdgeColor',cMd,'LineWidth',1.6);
                if m==1 && g==1 && p==1, hMs2Legend = hMss; end
            end
            % Four-line annotation: original mean +/- SD, swapped mean +/-
            % SD, then the main-seed original value marked with a square
            % and the main-seed swapped value marked with a cross (no
            % "main x / y" text).  BMA and DBMA share the SAME top band and
            % are separated HORIZONTALLY (left/right), so every text block
            % stays clearly above the data markers and never overlaps them.
            yTop = 0.97;
            % Annotation x is anchored to the segment centre with a fixed
            % +/- offset.  Text is LEFT-aligned, so the anchor is shifted
            % left by half a text block; this keeps each block above its
            % own marker column, leaves a clear gap between the two blocks
            % (no overlap), and prevents the right-most block from being
            % clipped at the axes edge.
            xTxt = (g-0.45)/2.10 + (p-1.5)*0.22 - 0.08;
            sq = char(9633);   % □, original role
            xm = char(215);    % ×, swapped role
            pm = char(177);    % ±
            txt1 = sprintf([sq ' %.3f ' pm ' %.3f'],mu(1),sd(1));
            txt2 = sprintf([xm ' %.3f ' pm ' %.3f'],mu(2),sd(2));
            txt3 = sprintf([sq ' %.3f'],Vmain(m,p,g));
            txt4 = sprintf([xm ' %.3f'],VmainSwap(m,p,g));
            text(ax,xTxt,yTop,txt1,'Units','normalized', ...
                 'HorizontalAlignment','left','VerticalAlignment','top', ...
                 'FontSize',7.5,'Color',col,'FontName','Times New Roman');
            text(ax,xTxt,yTop-0.055,txt2,'Units','normalized', ...
                 'HorizontalAlignment','left','VerticalAlignment','top', ...
                 'FontSize',7.5,'Color',col,'FontName','Times New Roman');
            text(ax,xTxt,yTop-0.110,txt3,'Units','normalized', ...
                 'HorizontalAlignment','left','VerticalAlignment','top', ...
                 'FontSize',7.5,'Color',cM,'FontName','Times New Roman');
            text(ax,xTxt,yTop-0.165,txt4,'Units','normalized', ...
                 'HorizontalAlignment','left','VerticalAlignment','top', ...
                 'FontSize',7.5,'Color',cMd,'FontName','Times New Roman');
        end
    end

    ylabel(ax,metLab{m},'FontSize',10);
    panelLab = strrep(metLab{m},' (%)','');
    xl = xlabel(ax,sprintf('(%s) %s',char(96+m),panelLab),'FontSize',10);
    set(xl,'Units','normalized','Position',[0.5 -0.14 0]);
    grid(ax,'on');
    set(ax,'GridLineStyle',':','GridColor',[0.75 0.75 0.75]);
    set(ax,'FontSize',9);
    box(ax,'off');
    if m==1
        lg = legend(ax,[hB1 hB2 hD1 hD2 hM hMs2Legend], ...
             {'BMA original','BMA swapped','DBMA original','DBMA swapped', ...
              'Main seed original','Main seed swapped'}, ...
             'Orientation','vertical','NumColumns',3,'Location','northoutside', ...
             'FontSize',7.5,'Box','off');
        % Two rows: squares (original) above crosses (swapped); each column
        % keeps one colour (BMA blue, DBMA red, main seed green).
        lg.Position = [0.11 0.928 0.78 0.045];
    end
end

saveas(f,fullfile(HERE,'Figure15.fig'));
print(f,fullfile(HERE,'Figure15.jpg'),'-djpeg','-r600');
close(f);
fprintf('written: Figure15.fig/.jpg in %s\n',HERE);
end

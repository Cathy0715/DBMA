function plot_figure14_2x5_preview()
% GENERATE_FIGURE14  Self-contained script for Fig. 14.
%
%   FIGURE NAME: Testing-period performance of BMA and DBMA across four
%   random seeds and the main seed (annotated values are the four-seed
%   mean +/- standard deviation).
%
%   Fig. 14: one panel per evaluation metric (10 metrics).  In each panel the
%   four study seeds are drawn as OPEN CIRCLES on a single vertical line and
%   the main seed as a CROSS, BMA (blue) on the left and DBMA (red) on the
%   right.  The four-seed mean +/- SD is annotated above each group.
%   No seed identifier is printed anywhere in the figure.
%
%   Data extraction and plotting are both performed here, from the saved
%   results_summary CSV files; no model or MCMC calculation is repeated.
%   Values are rounded to three decimals, consistent with the manuscript.
%
%   Run:  cd wjb/46; generate_figure14
%   Out:  Figure14.fig / Figure14.jpg  (in the same folder)

HERE = fileparts(mfilename('fullpath'));       % .../wjb/46
WJB  = fileparts(HERE);                        % .../wjb
A4   = fullfile(WJB,'GNV4 SEED A4');

% Seed identifiers are used ONLY to locate the CSV files; they are never
% displayed in the figure, table or text.
seedDir  = {'seed1','seed2','seed3','seed4'};
seedFile = {'results_summary_s354317.csv','results_summary_s129622.csv', ...
            'results_summary_s151438.csv','results_summary_s631669.csv'};
nSeed = numel(seedDir);

% Table 4 metrics first, then Table 6 metrics
metCols = {'NSE','KGE','REP_abs','REV_abs', ...
           'mRLBL_anal','mQS','mLS','mSS','mCRPS','CRC'};
metLab  = {'NSE','KGE','REP (%)','REV (%)', ...
           ['R' char(8321)],'QS','LS','SS','CRPS','CRC'};
nMet = numel(metCols);
methods = {'BMA','DBMA'};

%% ---------- data extraction ----------
% V(m,p,s): metric m, method p, study seed s ; Vm(m,p): main seed
V  = zeros(nMet,2,nSeed);
Vm = zeros(nMet,2);
for s = 1:nSeed
    f = fullfile(A4,seedDir{s},seedFile{s});
    if ~exist(f,'file'), error('Fig14: missing %s',f); end
    r = readtable(f,'Delimiter',',','VariableNamingRule','preserve');
    for p = 1:2
        idx = find(strcmp(r.Row,[methods{p} '_te']),1);
        if isempty(idx), error('Fig14: missing row %s in %s',[methods{p} '_te'],f); end
        for m = 1:nMet
            V(m,p,s) = r.(metCols{m})(idx);
        end
    end
end
fMain = fullfile(WJB,'results_summary_wjb_s7123.csv');
if ~exist(fMain,'file'), error('Fig14: missing %s',fMain); end
r = readtable(fMain,'Delimiter',',','VariableNamingRule','preserve');
for p = 1:2
    idx = find(strcmp(r.Row,[methods{p} '_te']),1);
    if isempty(idx), error('Fig14: missing row %s in %s',[methods{p} '_te'],fMain); end
    for m = 1:nMet
        Vm(m,p) = r.(metCols{m})(idx);
    end
end

%% ---------- plot ----------
set(0,'DefaultAxesFontName','Times New Roman');
set(0,'DefaultTextFontName','Times New Roman');
f = figure('Color','w','Units','centimeters','Position',[2 2 30 13]);
cB = [0.20 0.45 0.80];   % BMA blue
cD = [0.86 0.25 0.20];   % DBMA red

for m = 1:nMet
    ax = subplot(2,5,m);
    hold(ax,'on');
    valsAll = [reshape(V(m,1,:),1,[]) reshape(V(m,2,:),1,[]) Vm(m,:)];
    ymin = min(valsAll(:)); ymax = max(valsAll(:));
    span = ymax-ymin; if span==0, span=max(abs(ymax),1)*0.02; end

    for p = 1:2
        x   = p;
        col = cB; if p==2, col=cD; end
        v   = reshape(V(m,p,:),[],1);
        hSeed = scatter(ax, x*ones(1,nSeed), v, 60, col, 'o', ...
                'MarkerEdgeColor',col,'LineWidth',0.9);          % study seeds: open circles
        hMain = scatter(ax, x, Vm(m,p), 90, col, 'x', ...
                'MarkerEdgeColor',col,'LineWidth',1.6);          % main seed: cross
        mu = mean(v(:)); sd = std(v(:),0,1);
        ytxt = ymax + 0.10*span;
        text(ax, x, ytxt, sprintf(['%.3f ' char(177) ' %.3f'],mu,sd), ...
             'HorizontalAlignment','center','VerticalAlignment','bottom', ...
             'FontSize',7,'Color',col,'FontName','Times New Roman');
        if m==1
            if p==1, hB1=hSeed; hB2=hMain; else, hD1=hSeed; hD2=hMain; end
        end
    end

    ylim(ax,[ymin-0.18*span, ymax+0.42*span]);
    set(ax,'XTick',[1 2],'XTickLabel',{'BMA','DBMA'},'XLim',[0.45 2.55]);
    ylabel(ax,metLab{m},'FontSize',9);
    panelLab = strrep(metLab{m},' (%)','');                                % panel name omits %
    xl = xlabel(ax,sprintf('(%s) %s',char(96+m),panelLab),'FontSize',9);  % panel name on a new line below x tick labels
    set(xl,'Units','normalized','Position',[0.5 -0.14 0]);
    grid(ax,'on');
    set(ax,'GridLineStyle',':','GridColor',[0.75 0.75 0.75]);
    set(ax,'FontSize',8);
    box(ax,'off');
    if m==1
        lg = legend(ax,[hB1 hB2 hD1 hD2], ...
             {'BMA seeds','BMA main seed', ...
              'DBMA seeds','DBMA main seed'}, ...
             'Orientation','horizontal','Location','northoutside', ...
             'FontSize',8,'Box','off');
        lg.Position = [0.28 0.965 0.55 0.045];
    end
end

saveas(f,fullfile(HERE,'Figure14_2x5_preview.fig'));
print(f,fullfile(HERE,'Figure14_2x5_preview.jpg'),'-djpeg','-r600');
close(f);
fprintf('written: Figure14_2x5_preview.fig/.jpg in %s\n',HERE);
end

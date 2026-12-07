function R = DrawHeat()
% DRAWHEAT  Draw three-year (full-period) multi-metric heatmaps from V9.mat.
%
%   R = DrawHeat()
%
% Layout required by the paper:
%   * ONE figure containing THREE subplots stacked in THREE ROWS:
%     row 1 = W family, row 2 = D family, row 3 = B family.
%   * No title above each subplot; panel tag (a)/(b)/(c) placed BELOW each
%     subplot together with the short legend.
%   * Rows ordered as: probabilistic scores -> CRC -> deterministic metrics.
%   * X-axis tick labels use ONE decimal, e.g. D0.6(1), and carry the number
%     of failed original forecasts in parentheses.  Failure criterion:
%     pooled 3-year NSE < 0 of each original member M1-M9 (count 0-9).
%   * Cell numbers = raw DBMA-BMA; colour = who is better
%     (green DBMA better, red BMA better, white near zero).
%   * Each metric row uses its OWN red/green endpoints (row normalisation).
%   * ABSOLUTE DIFFERENCE ONLY: no percentage heatmap, no percentage CSV.
%
% Input : V9.mat in this same folder (BASE + D1-D9 + W1-W9 + B1-B9).
% Output: heatmaps_drawheat\  (PNG + CSV) in this same folder.

HERE    = fileparts(mfilename('fullpath'));
MATFILE = fullfile(HERE,'V9.mat');
OUTDIR  = fullfile(HERE,'heatmaps_drawheat');
if ~exist(OUTDIR,'dir'), mkdir(OUTDIR); end
set(groot,'DefaultFigureVisible','off');

S = load(MATFILE);
V = S.V9;

% ---------------- metric order: scores -> CRC -> deterministic -------------
% keys are the exact column names in V.metrics; names are display labels.
keys  = {'mCRPS','mQS','mLS','mSS','mRLBL_anal', ...   % probabilistic scores
         'CRC', ...                                    % coverage / reliability
         'NSE','KGE','RMSE','REP_abs','REV_abs'};      % deterministic
names = {'CRPS','QS','LS','SS','R1', ...
         'CRC', ...
         'NSE','KGE','RMSE','REP','REV'};
sense = [1 1 1 1 -1, 1, 1 1 -1 -1 -1];  % +1 larger better, -1 smaller better
nM = numel(keys);

% ---------------- full-period (three-year pooled) metric values ------------
met  = V.metrics;
scn  = V.scenarios;
scens = scn.scenario;
% keep family order BASE, D1-D9, W1-W9, B1-B9 as stored
famD = find(cellfun(@(c)strncmp(c,'D',1),scens))';
famW = find(cellfun(@(c)strncmp(c,'W',1),scens))';
% NOTE: 'BASE' also starts with 'B' -- exclude it explicitly.
famB = find(cellfun(@(c)strncmp(c,'B',1) && ~strcmp(c,'BASE'),scens))';
nS = numel(scens);
Bf = zeros(nM,nS); Df = zeros(nM,nS);
for i=1:nM
    key = keys{i};
    for s=1:nS
        rB = met(strcmp(met.scenario,scens{s}) & strcmp(met.model,'BMA'),:);
        rD = met(strcmp(met.scenario,scens{s}) & strcmp(met.model,'DBMA'),:);
        if isempty(rB) || isempty(rD)
            error('DrawHeat:missing','metric row missing for %s / %s',key,scens{s});
        end
        vb = rB.(key); vd = rD.(key);
        Bf(i,s) = vb(1);
        Df(i,s) = vd(1);
    end
end
Znum = Df - Bf;
Zcol = bsxfun(@times,Znum,sense(:));       % >0 DBMA better, <0 BMA better
% No percentage version: display and colour both use the raw DBMA-BMA
% difference only, so a positive number is always DBMA better (green).

% ---------------- failed original forecasts per scenario -------------------
% member_nse.failed_pooled is defined with the pooled 3-year NSE < 0 rule.
nm = V.member_nse;
failCount = zeros(1,nS);
minNse = zeros(1,nS);
for s=1:nS
    r = nm(strcmp(nm.scenario,scens{s}),:);
    failCount(s) = sum(r.failed_pooled);
    minNse(s) = min(r.NSE_pooled);
end

% ---------------- X labels with (failed count) -----------------------------
lbl = cell(1,nS);
for s=1:nS
    name = scens{s};
    d = scn.delta(s);
    switch name(1)
        case 'D', core = sprintf('D%.1f',1-d);
        case 'W', core = sprintf('W%.1f',1+d);
        case 'B', core = sprintf('B%.1f',d);
        otherwise, core = name;
    end
    lbl{s} = sprintf('%s(%d)',core,failCount(s));
end

% ---------------- plotted scenarios only (BASE excluded everywhere) -------
iPlot = [famD famW famB];               % 27 scenarios: D1-D9, W1-W9, B1-B9

% ---------------- scenario map CSV ----------------------------------------
Tmap = table(scens(iPlot), scn.mode(iPlot), scn.delta(iPlot), ...
    lbl(iPlot)', failCount(iPlot)', minNse(iPlot)', ...
    'VariableNames',{'scenario','mode','delta','plot_label', ...
                     'failed_original_models','min_pooled_NSE'});
writetable(Tmap,fullfile(OUTDIR,'drawheat_scenario_map.csv'));

Tw = array2table(Znum(:,iPlot),'RowNames',names,'VariableNames',scens(iPlot));
writetable(Tw,fullfile(OUTDIR,'drawheat_delta_full.csv'),'WriteRowNames',true);

% ---------------- ONE figure, 2x2 via subplot(2,2,i) ----------------------
% Cell(1,1)=W (a), (1,2)=D (b), (2,1)=B (c); cell(2,2) empty.
% The ONE colorbar belongs to the THIRD subplot (c) and sits right next to it.
% subplot(2,2,i) defines the parent; explicit tight Positions below remove the
% wide default gaps.  No axis image: heatmaps fill the whole axes box.
fams = {'W','D','B'};
idxFam = {famW,famD,famB};
cm = interp1([-1 0 1],[1 0.15 0.15; 1 1 1; 0.10 0.62 0.20],linspace(-1,1,256));
fig = figure('Color','w','Position',[60 60 1400 1150]);
h = zeros(1,3);
for f=1:3
    cols = idxFam{f};
    h(f) = subplot(2,2,f);
    tag = sprintf('(%c)', 'a'+f-1);          % (a) / (b) / (c)
    draw_matrix(Zcol(:,cols),Znum(:,cols),names,lbl(cols), ...
        '', tag, @fmt_delta, cm);
    set(h(f),'FontSize',7);
end
% ---- compact positions: [left bottom width height], figure-normalised ----
set(h(1),'Position',[0.075 0.575 0.400 0.360]);   % (a) W top-left
set(h(2),'Position',[0.545 0.575 0.400 0.360]);   % (b) D top-right
set(h(3),'Position',[0.075 0.100 0.400 0.360]);   % (c) B bottom-left
% ---- ONE colorbar, attached to the THIRD subplot (c), on its right ----
cb = colorbar(h(3),'Location','manual');
set(cb,'Position',[0.495 0.115 0.016 0.330]);
set(cb,'YDir','normal');
set(cb,'YTick',[-1 0 1], ...
    'YTickLabel',{'BMA better','0','DBMA better'},'FontSize',10);
% ---- save BOTH the PNG and the editable MATLAB figure ----
print(fig,fullfile(OUTDIR,'DrawHeat_WDB_full.png'),'-dpng','-r190');
hgsave(fig,fullfile(OUTDIR,'DrawHeat_WDB_full.fig'));
close(fig);

fprintf('DrawHeat saved absolute heatmap and CSVs into %s\n',OUTDIR);
fprintf('failed original models: D=%s | W=%s | B=%s\n', ...
    mat2str(failCount(famD)),mat2str(failCount(famW)),mat2str(failCount(famB)));
R = struct('Znum',Znum,'Zcol',Zcol, ...
           'failCount',failCount,'minNse',minNse,'labels',{lbl}, ...
           'metrics',{names},'outdir',OUTDIR);
end

% ------------------------------------------------------------------------- %
function draw_matrix(Zcol,Znum,ylbl,xlbl,ttl,ptag,fmt,cm)
% Each ROW (metric) is normalised independently by its own green/red
% endpoints, so metrics on different scales are all fully visible.
[nR,nC] = size(Zcol);
Zplot = nan(nR,nC);
for i=1:nR
    row = Zcol(i,:);
    valid = isfinite(row);
    pos = valid & row > 0;
    neg = valid & row < 0;
    if any(pos), gAdv = max(row(pos)); else, gAdv = 1; end
    if any(neg), rAdv = max(-row(neg)); else, rAdv = 1; end
    if gAdv <= 0, gAdv = 1; end
    if rAdv <= 0, rAdv = 1; end
    Zplot(i,pos) = row(pos)./gAdv;
    Zplot(i,neg) = row(neg)./rAdv;
    Zplot(i,valid & row==0) = 0;
end

imagesc(Zplot,[-1 1]); axis tight;   % fill the whole axes box (no narrow strip)
colormap(gca,cm); caxis([-1 1]);
set(gca,'XTick',1:numel(xlbl),'XTickLabel',xlbl, ...
        'YTick',1:numel(ylbl),'YTickLabel',ylbl,'FontSize',7);
xtickangle(70);
if ~isempty(ttl), title(ttl,'FontSize',10,'FontName','Microsoft YaHei'); end
% panel tag (a)/(b)/(c) only -- the "number = ..." line is removed entirely.
if ~isempty(ptag)
    xlabel(ptag,'FontName','Arial','FontSize',11,'FontWeight','bold');
end
for i=1:size(Zcol,1)
    for j=1:size(Zcol,2)
        if ~isfinite(Znum(i,j)), continue; end
        tc = 'k';
        if isfinite(Zplot(i,j)) && abs(Zplot(i,j)) > 0.58, tc = 'w'; end
        text(j,i,fmt(Znum(i,j)),'HorizontalAlignment','center', ...
            'VerticalAlignment','middle','FontSize',5.5,'Color',tc,'FontName','Arial');
    end
end
drawnow;
end

function s = fmt_delta(v)
if abs(v) < 5e-5, s = '0';
elseif abs(v) >= 100, s = sprintf('%+.1f',v);
elseif abs(v) >= 1, s = sprintf('%+.2f',v);
else, s = sprintf('%+.4f',v);
end
end

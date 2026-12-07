function generate_figure16()
% GENERATE_FIGURE16  Self-contained routine for Figure 16 of the WRR manuscript.
%
%   Figure 16 shows, for five random seeds (rows) and three perturbation
%   families (columns: D dry, W wet, B balanced), the difference
%       Delta = DBMA - BMA
%   for 11 evaluation metrics under epsilon = 0.10, 0.20, ..., 0.90.
%   Positive Delta (green) favours DBMA; negative Delta (red) favours BMA.
%   Each metric row is normalised by its own maximum absolute Delta, so that
%   equal positive and negative differences receive equal colour intensity.
%   The four driest dry cases (epsilon = 0.60-0.90) are plotted for
%   completeness but have no reference value: all nine original members fail
%   there and BMA itself produces negative NSE.
%
%   This single file performs ALL steps:
%     1. data extraction from the five V9.mat files,
%     2. drawing of the 5 x 3 heat-map panel,
%     3. saving of the figure files and the extracted numeric data.
%
%   Outputs (all written to this folder, wjb/47):
%     Figure16.png          high-resolution figure
%     Figure16.fig          editable MATLAB figure
%     Figure16_data.mat     extracted Delta, BMA/DBMA metric tables and labels
%
%   Run:  >> generate_figure16

%% ------------------------------------------------------------------ settings
HERE = fileparts(mfilename('fullpath'));          % .../wjb/47
WJB  = fileparts(HERE);                           % .../wjb

seedDirs = { ...
    fullfile(HERE,'TEST1'), ...
    fullfile(WJB,'GNV4 SEED A4','TEST1_V9_A4','s354317'), ...
    fullfile(WJB,'GNV4 SEED A4','TEST1_V9_A4','s129622'), ...
    fullfile(WJB,'GNV4 SEED A4','TEST1_V9_A4','s151438'), ...
    fullfile(WJB,'GNV4 SEED A4','TEST1_V9_A4','s631669')};
seedNames = {'Main seed','Seed 1','Seed 2','Seed 3','Seed 4'};

fams     = {'D','W','B'};
famNames = {'D (dry)','W (wet)','B (balanced)'};
epsilon  = 0.10:0.10:0.90;
nSeed    = numel(seedDirs);
nFam     = numel(fams);
nLevel   = numel(epsilon);

keys  = {'mCRPS','mQS','mLS','mSS','mRLBL_anal', ...
         'CRC','NSE','KGE','RMSE','REP_abs','REV_abs'};
names = {'CRPS','QS','LS','SS','R1','CRC','NSE','KGE','RMSE','REP','REV'};
sense = [1 1 1 1 -1, 1, 1 1 -1 -1 -1];
nM    = numel(keys);

% Symmetric red-white-green colour scale: white band covers +/-0.15.
cm = interp1([-1 -0.15 0 0.15 1], ...
             [0.85 0.20 0.20; 1 1 1; 1 1 1; 1 1 1; 0.20 0.85 0.20], ...
             linspace(-1,1,256));

%% ------------------------------------------------- 1. extract numeric data
allDelta = cell(nSeed,nFam);   % Delta = DBMA - BMA, nM x nLevel
allBMA   = cell(nSeed,nFam);   % raw BMA metrics
allDBMA  = cell(nSeed,nFam);   % raw DBMA metrics
allFail  = cell(nSeed,nFam);   % number of failed original members
allLabels= cell(nSeed,nFam);   % x-axis labels

for r = 1:nSeed
    matFile = fullfile(seedDirs{r},'V9.mat');
    if ~exist(matFile,'file'), error('Missing %s',matFile); end
    S = load(matFile);
    V = S.V9;
    met  = V.metrics;
    scn  = V.scenarios;
    nm   = V.member_nse;
    scens = scn.scenario;

    for f = 1:nFam
        fam = fams{f};
        idx = find(cellfun(@(c) strncmp(c,fam,1) && ~strcmp(c,'BASE'), scens) & ...
                   scn.delta <= epsilon(end)+1e-12);
        if numel(idx) < nLevel
            error('Seed %s / family %s: found only %d levels', ...
                  seedNames{r},fam,numel(idx));
        end
        [~,ord] = sort(scn.delta(idx));
        cols = idx(ord(1:nLevel));

        Bmat = zeros(nM,nLevel);
        Dmat = zeros(nM,nLevel);
        for i = 1:nM
            key = keys{i};
            for j = 1:nLevel
                sName = scens{cols(j)};
                rB = met(strcmp(met.scenario,sName) & strcmp(met.model,'BMA'),:);
                rD = met(strcmp(met.scenario,sName) & strcmp(met.model,'DBMA'),:);
                if isempty(rB) || isempty(rD)
                    error('Missing metric row: %s / %s',sName,key);
                end
                Bmat(i,j) = rB.(key)(1);
                Dmat(i,j) = rD.(key)(1);
            end
        end

        Znum = Dmat - Bmat;
        failCount = zeros(1,nLevel);
        for j = 1:nLevel
            rNm = nm(strcmp(nm.scenario,scens{cols(j)}),:);
            failCount(j) = sum(rNm.failed_pooled);
        end

        lbl = cell(1,nLevel);
        for j = 1:nLevel
            d = scn.delta(cols(j));
            switch fam
                case 'D', core = sprintf('D%.1f',d);   % D 族横轴直接显示扰动幅度 ϵ（0.1–0.9）
                case 'W', core = sprintf('W%.1f',d);   % W 族横轴同样显示扰动水平 ϵ（0.1–0.9）
                case 'B', core = sprintf('B%.1f',d);
            end
            lbl{j} = sprintf('%s(%d)',core,failCount(j));
        end

        allDelta{r,f}  = Znum;
        allBMA{r,f}    = Bmat;
        allDBMA{r,f}   = Dmat;
        allFail{r,f}   = failCount;
        allLabels{r,f} = lbl;
    end
end

dataFile = fullfile(HERE,'Figure16_data.mat');
save(dataFile,'seedNames','fams','famNames','epsilon','names', ...
     'allDelta','allBMA','allDBMA','allFail','allLabels');

%% ---------------------------------------------------------- 2. draw figure
fig = figure('Color','w','Visible','off','Units','centimeters', ...
             'Position',[1 1 38 38]);
axAll = gobjects(nSeed,nFam);

for r = 1:nSeed
    for f = 1:nFam
        Znum = allDelta{r,f};
        Zcol = bsxfun(@times,Znum,sense(:));
        ax = subplot(nSeed,nFam,(r-1)*nFam+f);
        axAll(r,f) = ax;
        draw_matrix(ax,Zcol,Znum,names,allLabels{r,f}, ...
                    f==1, r==nSeed, r==1, famNames{f}, @fmt_delta, cm);
        if f == 1
            ylabel(ax,seedNames{r},'FontName','Arial','FontSize',9, ...
                   'FontWeight','bold');
        end
    end
end

% Normalised axes positions: leave a right-hand strip for ONE colorbar.
left = 0.075; right = 0.900; bottom = 0.055; top = 0.925;
gapX = 0.014; gapY = 0.030;
w = (right-left-2*gapX)/nFam;
h = (top-bottom-(nSeed-1)*gapY)/nSeed;
for r = 1:nSeed
    for f = 1:nFam
        x = left + (f-1)*(w+gapX);
        y = top - r*h - (r-1)*gapY;
        set(axAll(r,f),'Position',[x y w h]);
    end
end

cb = colorbar(axAll(end,end),'Location','manual');
set(cb,'Position',[0.915 bottom 0.014 top-bottom]);
set(cb,'YDir','normal');
set(cb,'YTick',[-1 0 1], ...
       'YTickLabel',{'BMA better','0','DBMA better'},'FontSize',7.5, ...
       'FontName','Arial');

annotation('textbox',[0.075 0.947 0.86 0.035], ...
           'String','Perturbation ϵ = 0.1-0.9 (five seeds, D / W / B)', ...
           'EdgeColor','none','HorizontalAlignment','center', ...
           'FontSize',13,'FontWeight','bold','FontName','Arial');

%% ----------------------------------------------------------- 3. save all
outPng = fullfile(HERE,'Figure16.png');
outFig = fullfile(HERE,'Figure16.fig');
print(fig,outPng,'-dpng','-r240');
saveas(fig,outFig);
close(fig);
fprintf('saved: %s\n',outPng);
fprintf('saved: %s\n',outFig);
fprintf('saved: %s\n',dataFile);
end

% ------------------------------------------------------------------------- %
function draw_matrix(ax,Zcol,Znum,ylbl,xlbl,showY,showX,showTitle,ptag,fmt,cm)
[nR,nC] = size(Zcol);
Zplot = nan(nR,nC);
for i = 1:nR
    row = Zcol(i,:);
    valid = isfinite(row);
    adv = max(abs(row(valid)));       % symmetric normalisation within a row
    if adv <= 0, adv = 1; end
    Zplot(i,valid) = row(valid)./adv;
end

imagesc(ax,Zplot,[-1 1]);
axis(ax,'tight');
colormap(ax,cm);
caxis(ax,[-1 1]);
set(ax,'FontSize',6.6,'FontName','Arial','Layer','top');
set(ax,'YTick',1:nR,'XTick',1:nC);
set(ax,'TickLength',[0 0]);           % no tick marks
set(ax,'Box','on');                   % keep the outer frame
ax.XAxis.Color = 'k';
ax.YAxis.Color = 'k';
ax.XAxis.TickLabelColor = 'k';
ax.YAxis.TickLabelColor = 'k';

if showY
    set(ax,'YTickLabel',ylbl);
else
    set(ax,'YTickLabel',{});
end
if showX
    set(ax,'XTickLabel',xlbl);
    ax.XAxis.FontSize = 7.6;          % x labels one point larger
    xtickangle(ax,70);
else
    set(ax,'XTickLabel',{});
end
if showTitle
    title(ax,ptag,'FontName','Arial','FontSize',9,'FontWeight','bold');
end

for i = 1:nR
    for j = 1:nC
        if ~isfinite(Znum(i,j)), continue; end
        text(ax,j,i,fmt(Znum(i,j)), ...
             'HorizontalAlignment','center','VerticalAlignment','middle', ...
             'FontSize',7.0,'Color','k','FontName','Arial');
    end
end
drawnow;
end

% ------------------------------------------------------------------------- %
function s = fmt_delta(v)
if abs(v) < 5e-4, s = '0.000';
else, s = sprintf('%+.3f',v);
end
end

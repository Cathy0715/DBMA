function generate_perturbation_heatmaps_D5_WB9()
% GENERATE_PERTURBATION_HEATMAPS_D5_WB9
%   Final perturbation-experiment heatmap layout:
%     D (dry)      family: epsilon = 0.1-0.5  (5 levels; epsilon >= 0.6 all
%                            nine original ensemble members fail)
%     W (wet) / B (balanced): epsilon = 0.1-0.9  (9 levels; no member fails)
%
%   Layout: 5 rows (seeds) x 3 columns (D / W / B) of heatmaps.
%   Each heatmap has 11 metric rows; cell text = raw DBMA - BMA, colour =
%   DBMA better (green) / BMA better (red), symmetric within each row.
%
%   Output (in this folder):
%     Perturbation_heatmaps_5seeds_D0.1-0.5_WB0.1-0.9.png
%     Perturbation_heatmaps_5seeds_D0.1-0.5_WB0.1-0.9.fig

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
famNames = {'D (dry, ϵ = 0.1-0.5)','W (wet, ϵ = 0.1-0.9)', ...
            'B (balanced, ϵ = 0.1-0.9)'};
nSeed = numel(seedDirs);
nFam  = numel(fams);
maxLevel = 9;
nLevels  = [5 9 9];                              % D / W / B

keys  = {'mCRPS','mQS','mLS','mSS','mRLBL_anal', ...
         'CRC', ...
         'NSE','KGE','RMSE','REP_abs','REV_abs'};
names = {'CRPS','QS','LS','SS','R1','CRC','NSE','KGE','RMSE','REP','REV'};
sense = [1 1 1 1 -1, 1, 1 1 -1 -1 -1];
nM = numel(keys);

cm = interp1([-1 -0.15 0 0.15 1], ...
             [0.85 0.20 0.20; 1 1 1; 1 1 1; 1 1 1; 0.20 0.85 0.20], ...
             linspace(-1,1,256));

fig = figure('Color','w','Visible','off','Units','centimeters', ...
             'Position',[1 1 38 38]);
axAll = gobjects(nSeed,nFam);

for r = 1:nSeed
    matFile = fullfile(seedDirs{r},'V9.mat');
    if ~exist(matFile,'file'), error('Missing %s',matFile); end
    S = load(matFile);
    V = S.V9;
    met = V.metrics;
    scn = V.scenarios;
    nm  = V.member_nse;
    scens = scn.scenario;

    for f = 1:nFam
        fam = fams{f};
        nLevel = nLevels(f);
        idx = find(cellfun(@(c) strncmp(c,fam,1) && ~strcmp(c,'BASE'), scens) & ...
                   scn.delta <= maxLevel/10+1e-12);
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
        Zcol = bsxfun(@times,Znum,sense(:));

        failCount = zeros(1,nLevel);
        for j = 1:nLevel
            rNm = nm(strcmp(nm.scenario,scens{cols(j)}),:);
            failCount(j) = sum(rNm.failed_pooled);
        end
        lbl = cell(1,nLevel);
        for j = 1:nLevel
            d = scn.delta(cols(j));
            switch fam
                case 'D', core = sprintf('D%.1f',1-d);
                case 'W', core = sprintf('W%.1f',1+d);
                case 'B', core = sprintf('B%.1f',d);
            end
            lbl{j} = sprintf('%s(%d)',core,failCount(j));
        end

        ax = subplot(nSeed,nFam,(r-1)*nFam+f);
        axAll(r,f) = ax;
        draw_matrix(ax,Zcol,Znum,names,lbl, ...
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
           'String','Perturbation ϵ: D = 0.1-0.5, W/B = 0.1-0.9 (five seeds)', ...
           'EdgeColor','none','HorizontalAlignment','center', ...
           'FontSize',13,'FontWeight','bold','FontName','Arial');

outPng = fullfile(HERE,'Perturbation_heatmaps_5seeds_D0.1-0.5_WB0.1-0.9.png');
outFig = fullfile(HERE,'Perturbation_heatmaps_5seeds_D0.1-0.5_WB0.1-0.9.fig');
print(fig,outPng,'-dpng','-r240');
saveas(fig,outFig);
close(fig);
fprintf('saved: %s\n',outPng);
fprintf('saved: %s\n',outFig);
end

% ------------------------------------------------------------------------- %
function draw_matrix(ax,Zcol,Znum,ylbl,xlbl,showY,showX,showTitle,ptag,fmt,cm)
[nR,nC] = size(Zcol);
Zplot = nan(nR,nC);
for i = 1:nR
    row = Zcol(i,:);
    valid = isfinite(row);
    % Symmetric normalization: positive and negative values of the same
    % magnitude share ONE scale, so equal |differences| get equal colour
    % intensity (red vs. green) within a row.
    adv = max(abs(row(valid)));
    if adv <= 0, adv = 1; end
    Zplot(i,valid) = row(valid)./adv;
end

imagesc(ax,Zplot,[-1 1]);
axis(ax,'tight');
colormap(ax,cm);
caxis(ax,[-1 1]);
set(ax,'FontSize',6.6,'FontName','Arial','Layer','top');
set(ax,'YTick',1:nR,'XTick',1:nC);
set(ax,'TickLength',[0 0]);   % 去掉横纵轴刻度线，保留行列标签
set(ax,'Box','on');           % 保留子图外框
ax.XAxis.Color = 'k';         % 外框横线
ax.YAxis.Color = 'k';         % 外框纵线
ax.XAxis.TickLabelColor = 'k';
ax.YAxis.TickLabelColor = 'k';
if showY
    set(ax,'YTickLabel',ylbl);
else
    set(ax,'YTickLabel',{});
end
if showX
    set(ax,'XTickLabel',xlbl);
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
        tc = 'k';   % 所有数值文字统一黑色
        text(ax,j,i,fmt(Znum(i,j)), ...
             'HorizontalAlignment','center','VerticalAlignment','middle', ...
             'FontSize',6.0,'Color',tc,'FontName','Arial');
    end
end
drawnow;
end

function s = fmt_delta(v)
if abs(v) < 5e-4, s = '0.000';
else, s = sprintf('%+.3f',v);
end
end

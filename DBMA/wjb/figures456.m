%% figures456.m
% Reproduce manuscript Figures 4, 5 and 6. Figure 6 follows the manuscript
% logic: rank the nine raw ensemble members by absolute relative error;
% no BMA weight or BMA/DBMA distribution parameter is used.
% All input paths are derived relatively from this file (the wjb folder).
% Output: wjb/fig/Figure04.fig/.jpg, Figure05.fig/.jpg, Figure06.fig/.jpg

clear; close all; clc;
here     = fileparts(mfilename('fullpath'));
dbmaDir  = fileparts(here);
data3Dir = fileparts(dbmaDir);
outDir   = fullfile(here, 'fig');
if ~exist(outDir, 'dir'), mkdir(outDir); end

addpath(genpath(dbmaDir));
addpath(fullfile(data3Dir, 'miscellaneous'));
addpath(fullfile(data3Dir, 'postprocessing'));

% Data files (relative to this script)
QWJB  = fullfile(dbmaDir, 'dataQwjb.txt');              % original wjb data

S = load(QWJB);

idx_cal  = 1:5479;
idx_eval = 5480:7670;
Yall = S(:,11);
yall = S(:,10);
Dall = S(:,1:9);
yEval = S(idx_eval,10);
YY = S(idx_eval,11);

models = {'XAJ','GR4J','HYMOD','M1','M2','M3','M4','M5','M6'};
cols = [0.90 0.30 0.30; 0.30 0.70 0.90; 0.40 0.80 0.40; ...
        1.00 0.60 0.00; 0.60 0.20 0.80; 0.20 0.80 0.80; ...
        0.95 0.90 0.20; 0.60 0.40 0.20; 0.50 0.50 0.50];

set(0, 'DefaultAxesFontName', 'Times New Roman');
set(0, 'DefaultTextFontName', 'Times New Roman');
set(0, 'DefaultAxesFontSize', 10);

%% ============================ Figure 4 =================================
% Deterministic-metric comparison between calibration and validation periods.
res = cell(2,9);
for m=1:9
    res{1,m} = det_metrics(yall(idx_cal), Dall(idx_cal,m), Yall(idx_cal));
    res{2,m} = det_metrics(yEval, Dall(idx_eval,m), YY);
end
phaseNames = {'Calibration','Validation'};
f = figure('Color','w','Units','centimeters','Position',[2 2 16 8]);
for p=1:2
    subplot(1,2,p); yyaxis left
    repv = cellfun(@(z) abs(z(2)), res(p,:));
    revv = cellfun(@(z) abs(z(3)), res(p,:));
    b = bar([repv(:) revv(:)],0.7);
    % Manuscript style: light fill with black edge.
    b(1).FaceColor = [1.00 0.80 0.55]; b(1).EdgeColor = 'k';
    b(2).FaceColor = [0.60 0.85 0.60]; b(2).EdgeColor = 'k';
    % Place each number above its own bar centre (group width 0.7 -> +/-0.175)
    % so close-valued pairs (e.g. XAJ 6.9/4.4) no longer overlap.
    xb = (1:9)';
    text(xb-0.175, repv, arrayfun(@(v) sprintf('%.1f',v), repv, 'UniformOutput', false), ...
        'VerticalAlignment','bottom','HorizontalAlignment','center','FontSize',6);
    text(xb+0.175, revv, arrayfun(@(v) sprintf('%.1f',v), revv, 'UniformOutput', false), ...
        'VerticalAlignment','bottom','HorizontalAlignment','center','FontSize',6);
    ylabel('REP/REV (%)'); ylim([0 50]);
    set(gca,'YColor','k');              % manuscript: left axis black
    yyaxis right
    nsev = cellfun(@(z) z(1), res(p,:));
    kgev = cellfun(@(z) z(4), res(p,:));
    plot(nsev,'r-^','LineWidth',1.5); hold on;
    plot(kgev,'b-o','LineWidth',1.5);
    ylabel('NSE/KGE','Color','k'); ylim([0.5 1]);
    set(gca,'YColor',[0.80 0 0]);       % manuscript: right ticks red, label black
    set(gca,'XTick',1:9,'XTickLabel',models,'FontSize',8);
    xlabel(sprintf('Models\n(%c) %s', char(96+p), phaseNames{p}), 'FontSize',8);
    if p==2, legend('REP','REV','NSE','KGE','Location','north','FontSize',7); end
    grid off; box on;
end
save_fig(f, outDir, 'Figure04');

%% ============================ Figure 5 =================================
% Original plotFigure5.m body: scatter of simulation vs observation per model.
f = figure('Color','w','Units','centimeters','Position',[2 2 16 13]);
l2 = max(max(S));
for i=1:9
    subplot(3,3,i);
    plot(Dall(idx_eval,i), yEval, '.', 'Color', cols(i,:), 'MarkerSize',3); hold on;
    plot([0 l2],[0 l2],'k-');
    hold off;
    axLim = 8000;                       % manuscript axis 0-8000 with 2000 ticks
    axis([0 axLim 0 axLim]); axis square;
    set(gca,'XTick',0:2000:8000,'YTick',0:2000:8000,'FontSize',7);
    set(gca,'XTickLabelRotation',0,'XTickLabelRotationMode','manual');  % manuscript: horizontal x tick numbers
    xlabel(sprintf('Simulation streamflow\n(%c) %s', char(96+i), models{i}), 'FontSize',8);
    ylabel('Observation streamflow (m^3/s)', 'FontSize',8);
end
save_fig(f, outDir, 'Figure05');

%% ============================ Figure 6 =================================
% Manuscript logic: rank the nine raw members (M1-M9) at each day by their
% absolute relative error against observation, then count rank persistence.
% No BMA weight or BMA/DBMA distribution parameter is involved.
Qobs = S(:,10);
QM = S(:,1:9);
[m,K] = size(QM);
relErr = abs((QM - Qobs) ./ Qobs);
oord = zeros(m,K);
for i=1:m
    [~, idx] = sort(relErr(i,:), 'ascend');   % smaller error = better rank
    oord(i,:) = idx;
end
T = 1;
onemat = zeros(m, K);
for x=1:K
    for t=1:m-T
        onet1 = oord(t,x);
        for y=1:K
            onet2 = oord(t+T,y);
            if onet1 == onet2
                onemat(t,y) = 1;
            else
                onemat(t,y) = 0;
            end
        end
    end
    rate(x,:) = sum(onemat)/(m-T);
end
f = figure('Color','w','Units','centimeters','Position',[2 2 9 9]);
cmap = hot;
rmax = max(rate(:));
imagesc(rate); colormap(gca, cmap); caxis(gca,[0 rmax]);
colorbar('FontSize',7);
set(gca,'XTick',1:K,'YTick',1:K,'FontSize',7);
xlabel('t+1', 'FontSize',7); ylabel('t', 'FontSize',7);
for i=1:K
    for j=1:K
        txt = num2str(rate(i,j), '%0.2f');
        % Pick digit colour from background luminance for readability.
        ci = max(1, min(size(cmap,1), round((rate(i,j)/rmax)*(size(cmap,1)-1))+1));
        lum = 0.299*cmap(ci,1) + 0.587*cmap(ci,2) + 0.114*cmap(ci,3);
        if lum < 0.5, clr = 'w'; else, clr = 'k'; end
        text(j, i, txt, 'HorizontalAlignment','center', 'VerticalAlignment','middle', ...
            'Color', clr, 'FontSize',6);
    end
end
save_fig(f, outDir, 'Figure06');

fprintf('DONE: Figures 4, 5, 6 saved to %s\n', outDir);

%% --------------------------- local helpers -----------------------------
function save_fig(f, outDir, name)
    set(f, 'Color', 'w');
    saveas(f, fullfile(outDir, [name '.fig']));
    print(f, fullfile(outDir, [name '.jpg']), '-djpeg', '-r600');
    close(f);
end

function m = det_metrics(obs, sim, yr)
% Deterministic metrics averaged by year: NSE, REP, REV, KGE.
    yrs = unique(yr);
    nse = zeros(numel(yrs),1); rep = zeros(numel(yrs),1); rev = zeros(numel(yrs),1);
    for k=1:numel(yrs)
        ix = (yr==yrs(k));
        [nse(k), rep(k), rev(k)] = ErrAna1(obs(ix), sim(ix), sum(ix));
    end
    nse = mean(nse); rep = mean(abs(rep)); rev = mean(abs(rev));
    kge = compKGE_annual(obs(:), sim(:), yr(:));   % KGE yearly average, same as NSE
    m = [nse rep rev kge];
end

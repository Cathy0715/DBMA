function generate_leaf_SI_figures_S6_S7()
% GENERATE_LEAF_SI_FIGURES_S6_S7  Supplementary figures for the Leaf River
%   case, in the layout of the Wangjiaba SI Figures S1-S5.
%
%   Figure S6 (like SI Fig. S1): trace plots of the 16 parameters of the
%       selected configuration (lognormal, group heteroscedastic, seed 46802).
%       Layout 8 rows x 2 columns: col1 = 8 BMA weights (w1-w8),
%       col2 = 8 variance coefficients (c1-c8).  Four DREAM(ZS) chains,
%       grey dashed burn-in line at the first 10% of T.
%
%   Figure S7: 4 x 4 histogram panels of all 16 posterior parameters
%       (relative density, red cross = posterior mode output.ML).
%   Figure S8 (like SI Fig. S5): DREAM(ZS) acceptance-rate curve as a
%       separate figure. Posterior window = last 90% of each chain
%       (burn = 10% of T).
%
%   Data : <Leaf>/chain_lognormal_V4_s46802.mat   (chain)
%          <Leaf>/cal_lognormal_V4_s46802.mat     (output.ML, output.AR)
%   Output: <Leaf>/Leaf_FigureS6.png/.fig
%           <Leaf>/Leaf_FigureS7.png/.fig
%           <Leaf>/Leaf_FigureS8.png/.fig
%   Run   : generate_leaf_SI_figures_S6_S7

HERE = fileparts(mfilename('fullpath'));
chainFile = fullfile(HERE,'chain_lognormal_V4_s46802.mat');
calFile   = fullfile(HERE,'cal_lognormal_V4_s46802.mat');
S = load(chainFile,'chain');   ch = S.chain; clear S;
C = load(calFile,'output');    ML = C.output.ML;
AR = C.output.AR;              % native DREAM(ZS) acceptance rate, [gen, rate%]
clear C;
[T, nCol, N] = size(ch);
d = nCol - 1;                       % 16 parameters; last column = loglik
if d ~= 16, error('expected 16 parameters, found %d',d); end
burn = round(0.1*T);

% four chain colours (same as SI Fig. S1)
cc = [0.20 0.40 0.80; 0.85 0.35 0.20; 0.20 0.60 0.30; 0.60 0.30 0.70];
% histogram palette (same as SI Figs. S2-S5)
pal = [0.40 0.67 0.84; 0.91 0.60 0.46; 0.68 0.80 0.51; 0.96 0.82 0.48; ...
       0.70 0.51 0.73; 0.78 0.45 0.51; 0.40 0.81 0.81; 0.60 0.60 0.60];

% pooled posterior (last 90%, all 4 chains), parameter columns preserved
post = ch(burn+1:end, 1:d, :);
beta = reshape(permute(post,[1 3 2]), [], d);

%% ================= Figure S6 : trace plots =================
f = figure('Color','w','Position',[70 30 900 1600]);
step = max(1, ceil(T/16000)); idx = 1:step:T;
ax = gobjects(d,1);
for k = 1:d
    grp = ceil(k/8); row = k - 8*(grp-1);       % 1=weights, 2=variance coeff
    ax(k) = subplot(8,2,2*(row-1)+grp); hold on;
    h = gobjects(N,1);
    for c = 1:N
        h(c) = plot(idx, ch(idx,k,c), '-', 'Color', cc(c,:), 'LineWidth', 0.45);
    end
    if k==1, hFirst = h; end
    xline(burn,'--','Color',[0.45 0.45 0.45],'LineWidth',1.0);
    q = quantile(reshape(ch(:,k,:),[],1),[0.005 0.995]);
    pad = 0.06*diff(q); ylim([q(1)-pad q(2)+pad]); xlim([1 T]);
    if grp==1
        ylabel(sprintf('$\\omega_%d^{BMA}$',row),'FontSize',11,'Interpreter','latex');
    else
        ylabel(sprintf('$c_%d$',row),'FontSize',11,'Interpreter','latex');
    end
    if row==8, xlabel('Iteration','FontSize',10); end
    if row==1
        colTitles = {'BMA weights','Variance coefficients'};
        title(colTitles{grp},'FontSize',11,'FontWeight','normal');
    end
    set(gca,'FontSize',8,'FontName','Times New Roman','LineWidth',0.8,'Box','on', ...
        'XTick',[0 50000 100000 150000 200000],'TickLabelInterpreter','tex');
    if row==8, xticklabels({'0','5e4','1e5','1.5e5','2e5'}); else, xticklabels({}); end
end
for k=1:d
    p=get(ax(k),'Position'); p(2)=p(2)-0.015; p(4)=p(4)-0.015; set(ax(k),'Position',p);
end
leg=legend(ax(1),hFirst,'Chain 1','Chain 2','Chain 3','Chain 4', ...
    'Orientation','horizontal','FontSize',8,'Box','off');
leg.ItemTokenSize=[12 5];
set(leg,'Units','normalized','Position',[0.32 0.985 0.36 0.015]);
saveFigure(f,'Leaf_FigureS6',HERE);
fprintf('S6 written: T=%d burn=%d thin=%d, %d chains x %d params\n',T,burn,step,N,d);

%% ================= Figure S7 : all posterior distributions ===============
f = figure('Color','w','Position',[60 30 1180 900]);
nbins = 20;
for k = 1:d
    subplot(4,4,k);
    [M,edges] = histcounts(beta(:,k),nbins,'Normalization','countdensity');
    X = 0.5*(edges(1:end-1)+edges(2:end)); M = M./max(M);
    hb = bar(X,M,1,'EdgeColor','k','LineWidth',0.4); set(hb,'FaceColor',pal(mod(k-1,8)+1,:));
    hold on; plot(ML(k),1,'rx','MarkerSize',12,'LineWidth',2.2);
    dx = 0.08*(max(X)-min(X));
    xlim([min([X(1) ML(k)])-dx max([X(end) ML(k)])+dx]); ylim([0 1.03]);
    lab = sprintf('$\\omega_%d^{BMA}$',k); if k>8, lab = sprintf('$c_%d$',k-8); end
    xlabel(lab,'FontSize',12,'Interpreter','latex');
    if mod(k-1,4)==0, ylabel('Marginal density','FontSize',10,'Interpreter','latex'); end
    set(gca,'FontSize',9,'LineWidth',0.9,'Box','off');
end
saveFigure(f,'Leaf_FigureS7',HERE);
fprintf('S7 written: 16 posterior panels\n');

%% ================= Figure S8 : acceptance rate (like WJB S5) =============
% Acceptance rate is the native DREAM(ZS) record in cal.output.AR, stored
% as [generation, rate%]. The first row is undefined and dropped.
a = AR(2:end,:);                       % drop the first NaN row
f = figure('Color','w','Position',[100 100 760 560]);
plot(a(:,1),a(:,2),'r-','LineWidth',1.5); hold on;
xlabel('DREAM_{(ZS)}: Number of generations','FontSize',13);
ylabel('Acceptance rate (%)','FontSize',13);
xlim([0 max(a(:,1))]); ylim([0 1.2*max(a(:,2))]);
set(gca,'FontSize',12,'Box','on','LineWidth',1); grid off;
saveFigure(f,'Leaf_FigureS8',HERE);
fprintf('S8 written: AR curve (%d pts, %.2f-%.2f%%, generations up to %.0f)\n', ...
    size(a,1),min(a(:,2)),max(a(:,2)),max(a(:,1)));
end

function saveFigure(f,name,outDir)
set(f,'PaperPositionMode','auto');
print(f,fullfile(outDir,[name '.png']),'-dpng','-r600');
saveas(f,fullfile(outDir,[name '.fig']));
close(f);
end

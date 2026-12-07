function generate_SI_figures_s7123(which)
% GENERATE_SI_FIGURES_S7123  Recreate Supplementary Figures S2-S5 using the
%   final seed-7123 chain (generalized normal, VAR=4, Wangjiaba interval basin).
%
%   S2  Marginal posteriors of the 9 BMA weights  (w1-w9)
%   S3  Marginal posteriors of the 9 variance coefficients (c1-c9)
%   S4  Marginal posteriors of the 9 shape parameters (tau1-tau9)
%   S5  DREAM(ZS) acceptance rate evolution
%
%   Layout follows SI.docx: 3x3 histogram panels, relative-density bars,
%   red cross = posterior mode (output.ML), Times New Roman/Latex labels.
%
%   Data : <wjb>/Marg Dis Ana/chains/chain_T12000_gnormal_V4_s7123.mat
%          <wjb>/cal_T12000_gnormal_V4_s7123.mat  (output.ML, output.AR)
%   Posterior window: last 90% of each of the 4 chains (burn = 10% of T).
%
%   Output: <wjb>/fig/SI/SI_FigureS2.png/.fig  ... S5
%   Run:    cd wjb; generate_SI_figures_s7123          % all four
%           cd wjb; generate_SI_figures_s7123('S5')    % one panel only

if nargin < 1, which = 'all'; end

HERE = fileparts(mfilename('fullpath'));
chainFile = fullfile(HERE,'Marg Dis Ana','chains','chain_T12000_gnormal_V4_s7123.mat');
calFile   = fullfile(HERE,'cal_T12000_gnormal_V4_s7123.mat');
outDir    = fullfile(HERE,'fig','SI');
if ~exist(outDir,'dir'), mkdir(outDir); end

S = load(chainFile,'chain');
ch = S.chain; clear S;
[T, nCol, N] = size(ch);
d = nCol - 1;                       % 27 parameters; last column = loglik
burn = round(0.1*T);
post = ch(burn+1:end, 1:d, :);      % T*0.9 x 27 x 4
beta = cell(N,1);
for c = 1:N
    beta{c} = post(:,:,c);          % each chain: T*0.9 x 27, columns intact
end
beta = vertcat(beta{:});            % pooled, parameter columns preserved

C = load(calFile,'output');
ML  = C.output.ML;                  % 1 x 27, MAP of the same 90% window
AR  = C.output.AR;                  % generation x acceptance rate (%)
clear C;

% palette sampled from the original SI figures (tab10-like, 9 colours)
pal = [0.40 0.67 0.84;   % 1 blue
       0.91 0.60 0.46;   % 2 orange
       0.68 0.80 0.51;   % 3 green
       0.96 0.82 0.48;   % 4 yellow
       0.70 0.51 0.73;   % 5 purple
       0.78 0.45 0.51;   % 6 red
       0.40 0.81 0.81;   % 7 cyan
       0.60 0.60 0.60;   % 8 grey
       0.90 0.70 0.80];  % 9 pink

nbins = 20;

if strcmp(which,'all') || strcmp(which,'S2')
    drawHistogramFigure(beta(:,1:9),  ML(1:9),  pal, ...
        arrayfun(@(k) sprintf('$\\omega_%d^{BMA}$',k), 1:9, 'UniformOutput',false), ...
        'SI_FigureS2', outDir, nbins);
end
if strcmp(which,'all') || strcmp(which,'S3')
    drawHistogramFigure(beta(:,10:18),ML(10:18),pal, ...
        arrayfun(@(k) sprintf('$c_%d$',k), 1:9, 'UniformOutput',false), ...
        'SI_FigureS3', outDir, nbins);
end
if strcmp(which,'all') || strcmp(which,'S4')
    drawHistogramFigure(beta(:,19:27),ML(19:27),pal, ...
        arrayfun(@(k) sprintf('$\\tau_%d$',k), 1:9, 'UniformOutput',false), ...
        'SI_FigureS4', outDir, nbins);
end

% ---- S5: acceptance rate --------------------------------------------------
if strcmp(which,'all') || strcmp(which,'S5')
    f = figure('Color','w','Position',[100 100 760 560]);
    a = AR(2:end,:);                % drop the first NaN row
    plot(a(:,1), a(:,2), 'r-', 'LineWidth', 1.5); hold on;
    xlabel('DREAM_{(ZS)}: Number of generations','FontSize',13);
    ylabel('Acceptance rate (%)','FontSize',13);
    xlim([0 max(a(:,1))]);
    ylim([0 1.2*max(a(:,2))]);
    set(gca,'FontSize',12,'Box','on','LineWidth',1);
    grid off;
    saveFigure(f, 'SI_FigureS5', outDir);
    fprintf('S5: %d points, rate %.2f-%.2f%%, generations up to %.0f\n', ...
        size(a,1), min(a(:,2)), max(a(:,2)), max(a(:,1)));
end
fprintf('done. posterior draws = %d x %d, burn = %d\n', size(beta,1), d, burn);
end

function drawHistogramFigure(B, ml, pal, labels, fname, outDir, nbins)
f = figure('Color','w','Position',[60 40 1180 900]);
for k = 1:9
    subplot(3,3,k);
    [M, edges] = histcounts(B(:,k), nbins, 'Normalization','countdensity');
    X = 0.5*(edges(1:end-1)+edges(2:end));
    M = M ./ max(M);                % relative density, scaled to [0,1]
    h = bar(X, M, 1, 'EdgeColor','k','LineWidth',0.4);
    set(h,'FaceColor',pal(k,:));
    hold on;
    plot(ml(k), 1, 'rx', 'MarkerSize',13, 'LineWidth',2.5);
    dx = 0.08*(max(X)-min(X));
    xlim([min([X(1) ml(k)])-dx, max([X(end) ml(k)])+dx]);
    ylim([0 1.03]);
    xlabel(labels{k},'FontSize',14,'Interpreter','latex');
    if mod(k,3)==1
        ylabel('Marginal density','FontSize',12,'Interpreter','latex');
    end
    set(gca,'FontSize',11,'LineWidth',1,'Box','off');
end
saveFigure(f, fname, outDir);
fprintf('%s written (mode range %.4g - %.4g)\n', fname, min(ml), max(ml));
end

function saveFigure(f, name, outDir)
png = fullfile(outDir,[name '.png']);
fig = fullfile(outDir,[name '.fig']);
set(f,'PaperPositionMode','auto');
print(f, png, '-dpng', '-r600');
saveas(f, fig);
close(f);
end

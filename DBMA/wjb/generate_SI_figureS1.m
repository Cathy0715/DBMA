function generate_SI_figureS1()
% GENERATE_SI_FIGURES1  Trace plots of the 27 parameters for the selected
%   BMA configuration (generalized normal distribution with group
%   heteroscedastic variance; seed 7123), Wangjiaba interval basin.
%
%   Layout : 9 rows x 3 columns, one parameter class per COLUMN:
%            column 1 = 9 BMA weights        (w1-w9, top to bottom)
%            column 2 = 9 variance coeff.    (c1-c9, top to bottom)
%            column 3 = 9 shape parameters   (tau1-tau9, top to bottom)
%            x-axis ticks and 'Iteration' label appear only on the bottom row.
%   Lines  : four DREAM(ZS) chains in different colours; vertical grey
%            dashed line marks the burn-in boundary (first 10% of T).
%   Data   : <wjb>/Marg Dis Ana/chains/chain_T12000_gnormal_V4_s7123.mat
%   Output : <wjb>/fig/SI/SI_FigureS1.png and .fig   (600 dpi)
%   Run    : cd wjb; generate_SI_figureS1

HERE   = fileparts(mfilename('fullpath'));
inFile = fullfile(HERE,'Marg Dis Ana','chains','chain_T12000_gnormal_V4_s7123.mat');
outDir = fullfile(HERE,'fig','SI');
if ~exist(outDir,'dir'), mkdir(outDir); end

S = load(inFile,'chain');
ch = S.chain; clear S;
[T, nCol, nChain] = size(ch);
d = nCol - 1;                       % last column is the log-likelihood
burn = round(0.1*T);

% Thin for legibility: ~16k points per chain still resolves the mixing.
step = max(1, ceil(T/16000));
idx  = 1:step:T;

% Four distinguishable chain colours
cc = [0.20 0.40 0.80;               % chain 1 - blue
      0.85 0.35 0.20;               % chain 2 - orange
      0.20 0.60 0.30;               % chain 3 - green
      0.60 0.30 0.70];              % chain 4 - purple

f = figure('Color','w','Position',[50 30 1500 1750]);
ax = gobjects(d,1);
names = cell(3,9);
for k = 1:9
    names{1,k} = sprintf('$\\omega_%d^{BMA}$',k);
    names{2,k} = sprintf('$c_%d$',k);
    names{3,k} = sprintf('$\\tau_%d$',k);
end
colTitle = {'BMA weights','Variance coefficients','Shape parameters'};

for k = 1:d
    grp = ceil(k/9);                % 1=omega, 2=c, 3=tau
    row = k - 9*(grp-1);
    % column = class (grp), row = index within class -> one class per column
    ax(k) = subplot(9,3,3*(row-1) + grp);
    hold on;

    h = gobjects(nChain,1);
    for c = 1:nChain
        v = ch(idx,k,c);
        h(c) = plot(idx, v, '-', 'Color', cc(c,:), 'LineWidth', 0.45);
    end
    if k == 1, hFirst = h; end

    % burn-in boundary
    xline(burn, '--', 'Color', [0.45 0.45 0.45], 'LineWidth', 1.0);

    % y limits from full-chain 0.5%-99.5% quantiles, padded
    q = quantile(reshape(ch(:,k,:),[],1), [0.005 0.995]);
    pad = 0.06*diff(q);
    ylim([q(1)-pad, q(2)+pad]);
    xlim([1 T]);

    ylabel(names{grp,row}, 'FontSize', 12, 'Interpreter', 'latex');
    if row == 9
        xlabel('Iteration', 'FontSize', 11);
    end
    if row == 1
        title(colTitle{grp}, 'FontSize', 12, 'FontWeight', 'normal');
    end
    set(gca, 'FontSize', 9, 'FontName', 'Times New Roman', ...
             'LineWidth', 0.8, 'Box', 'on', ...
             'XTick', [0 100000 200000 300000], ...
             'TickLabelInterpreter', 'tex');
    if row == 9
        xticklabels({'0','1e5','2e5','3e5'});
    else
        xticklabels({});
    end
end

% Free a strip at the top of the figure for the legend
for k = 1:d
    p = get(ax(k),'Position');
    p(2) = p(2) - 0.022;
    p(4) = p(4) - 0.022;
    set(ax(k),'Position',p);
end
leg = legend(ax(1), hFirst, 'Chain 1','Chain 2','Chain 3','Chain 4', ...
    'Orientation','horizontal', 'FontSize', 9, 'Box','off');
leg.ItemTokenSize = [12 5];
set(leg,'Units','normalized','Position',[0.36 0.975 0.28 0.018]);

set(f,'PaperPositionMode','auto');
png = fullfile(outDir,'SI_FigureS1.png');
fig = fullfile(outDir,'SI_FigureS1.fig');
print(f, png, '-dpng', '-r600');
saveas(f, fig);
close(f);
fprintf('SI_FigureS1 written: T=%d, burn=%d, thin=%d, %d chains x %d params\n', ...
    T, burn, step, nChain, d);
end

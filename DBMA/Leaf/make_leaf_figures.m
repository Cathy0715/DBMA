%% make_leaf_figures.m
% Leaf River figures for the revised manuscript.
%   Figure 17: (a) Containing Ratio & (b) Dispersion Index in a 1x2 row,
%              at confidence levels 5%-95%, BMA/DBMA in op & te.
%   Figure 18: PQQ plots of BMA and DBMA for op & te periods.
% Data source: bma_results_<tag>.mat / dbma_results_<tag>.mat in this folder.
% Output: Leaf_Figure17.jpg/.fig and Leaf_Figure18.jpg/.fig in this folder.

clear; close all;
HERE = fileparts(mfilename('fullpath'));          % DBMA/Leaf
DBMA = fileparts(HERE);
MODULES = fileparts(DBMA);
addpath(genpath(DBMA));
addpath(fullfile(MODULES,'miscellaneous'));
addpath(fullfile(MODULES,'postprocessing'));

CALTAG = 'lognormal_V4_s46802';
B = load(fullfile(HERE,['bma_results_' CALTAG '.mat']));
M = load(fullfile(HERE,['dbma_results_' CALTAG '.mat']));

set(0,'DefaultAxesFontName','Times New Roman');
set(0,'DefaultTextFontName','Times New Roman');
set(0,'DefaultAxesFontSize',10);
cols = [0.90 0.30 0.30; 0.30 0.70 0.90; 0.40 0.80 0.40; 1.00 0.60 0.00];

levels = 95:-5:5;
crB1 = B.bmaOp.coverage(:)'; crB2 = B.bmaTe.coverage(:)';
crD1 = M.dbmaOp.coverage(:)'; crD2 = M.dbmaTe.coverage(:)';
% dispersion_index needs observed discharge; reload from cal file S.
rc = load(fullfile(HERE,['cal_' CALTAG '.mat']));
S = rc.S; idx_op = 7891:10520; idx_te = 10521:13150;
y_op = S(idx_op,9); y_te = S(idx_te,9);
diB1 = dispersion_index(B.bmaOp.pred,y_op);
diB2 = dispersion_index(B.bmaTe.pred,y_te);
diD1 = dispersion_index(M.dbmaOp.pred,y_op);
diD2 = dispersion_index(M.dbmaTe.pred,y_te);
fprintf('DI means: BMA_op=%.4f  DBMA_op=%.4f  BMA_te=%.4f  DBMA_te=%.4f\n', ...
        mean(diB1), mean(diD1), mean(diB2), mean(diD2));

%% ================= Leaf-Fig-A : CR & DI (Figure 17, 1x2) =================
f = figure('Color','w','Units','centimeters','Position',[2 2 16 7]);
subplot(1,2,1);
plot(levels,levels,'k--','LineWidth',1.2); hold on;
plot(levels,crB1,'bo-','MarkerSize',3,'LineWidth',1);
plot(levels,crB2,'bs-','MarkerSize',3,'LineWidth',1);
plot(levels,crD1,'ro-','MarkerSize',3,'LineWidth',1);
plot(levels,crD2,'rs-','MarkerSize',3,'LineWidth',1);
xpanel(gca,'Nominal Confidence Level','(a) Containing Ratio',8);
ylabel('Containing Ratio'); grid on; box on;
legend('Ideal (1:1)','BMA in Operational Period','BMA in Testing Period', ...
       'DBMA in Operational Period','DBMA in Testing Period','Location','northwest','FontSize',7);
subplot(1,2,2);
bb = bar(levels,[diB1;diB2;diD1;diD2]',0.7);
bb(1).FaceColor=cols(1,:); bb(2).FaceColor=cols(2,:);
bb(3).FaceColor=[0 0 0];   bb(4).FaceColor=cols(4,:);
xpanel(gca,'Nominal Confidence Level','(b) Dispersion Index',8);
ylabel('Dispersion Index'); grid on; box on;
legend('BMA in Operational Period','BMA in Testing Period', ...
       'DBMA in Operational Period','DBMA in Testing Period','Location','northwest','FontSize',7);
save_fig(f,HERE,'Leaf_Figure17');

%% ================= Leaf-Fig-B : PQQ =================
f = figure('Color','w','Units','centimeters','Position',[2 2 14 6]);
for p=1:2
    subplot(1,2,p);
    if p==1
        zb=sort(B.bmaOp.cdf_Y); zd=sort(M.dbmaOp.cdf_Y);
    else
        zb=sort(B.bmaTe.cdf_Y); zd=sort(M.dbmaTe.cdf_Y);
    end
    N=numel(zb); pos=(1:N)'/N;
    plot(zb,pos,'b-','LineWidth',1.2); hold on;
    plot(zd,pos,'r-','LineWidth',1.2);
    plot([0 1],[0 1],'k-');
    axis([0 1 0 1]); axis square;
    ylabel('Quantile of uniform distribution');
    phase = {'Operational Period','Testing Period'};
    xpanel(gca,'PIT',sprintf('(%c) %s',char(96+p),phase{p}),8);
    if p==2, legend('BMA','DBMA','Ideal','Location','southeast','FontSize',7); end
end
save_fig(f,HERE,'Leaf_Figure18');

fprintf('Saved Leaf_Figure17 (CR+DI) and Leaf_Figure18 (PQQ) (jpg+fig) in %s\n',HERE);
disp('DONE make_leaf_figures');

%% =============== local functions (from plot_paper_figures.m) ===============
function save_fig(f,outDir,name)
    set(f,'Color','w');
    saveas(f,fullfile(outDir,[name '.fig']));
    print(f,fullfile(outDir,[name '.jpg']),'-djpeg','-r600');
    close(f);
end
function xpanel(ax,xtext,panelText,fs)
    if nargin<4, fs=8; end
    if isempty(xtext), xlabel(ax,panelText,'FontSize',fs);
    else, xlabel(ax,sprintf('%s\n%s',xtext,panelText),'FontSize',fs); end
end
function di = dispersion_index(pred,y)
    y=y(:); di=zeros(1,19); k1=1; k2=size(pred,2);
    for i=1:19
        di(i)=mean(abs(pred(:,k2)-pred(:,k1))./y,'omitnan');
        k1=k1+1; k2=k2-1;
    end
end

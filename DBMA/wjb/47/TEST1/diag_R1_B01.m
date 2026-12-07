function diag_R1_B01()
% DIAG_R1_B01  Diagnose why at B1 (delta=0.10) the R1 (Renard 2011
% reliability) is better for BMA than DBMA, while DBMA wins everywhere else.
%
% Read-only diagnostic: recomputes BMA/DBMA predictive distributions for
% BASE, B1, B2 and inspects the PIT histograms and interval geometry.
% No result file is overwritten.

HERE    = fileparts(mfilename('fullpath'));
WJBDIR  = fileparts(fileparts(HERE));
DBMADIR = fileparts(WJBDIR);
MODULES = fileparts(DBMADIR);
addpath(genpath(MODULES));

dbBase = load(fullfile(WJBDIR,'dbma_results_wjb_s7123.mat'));
bmBase = load(fullfile(WJBDIR,'bma_results_wjb_s7123.mat'));
lamStar = dbBase.lamStar;
options = dbBase.options; options.print='no'; options.postproc='yes';
output  = bmBase.output;
method='bma'; a=zeros(1,9); b=ones(1,9);

S = load(fullfile(DBMADIR,'dataQwjb.txt'));
idx = 5480:7670; YY = S(idx,11); k = YY>=2008;
D = S(idx(k),1:9); y0 = S(idx(k),10); Y = YY(k);
q50 = median(y0);
sgn = ones(size(y0)); sgn(y0<q50) = -1;

scen = {'BASE','B1','B2'};
yf = {ones(size(y0)), 1+0.10*sgn, 1+0.20*sgn};

fprintf('\n=== PIT reliability diagnostic (Renard 2011 R1, smaller is better) ===\n');
fprintf('pooled median = %.4f, nPos=%d nNeg=%d\n\n',q50,sum(sgn>0),sum(sgn<0));

for s=1:numel(scen)
    yp = y0 .* yf{s};
    [bv,~] = MODELAVG_eval(method,D,yp,options,a,b,output);
    dv = MOD_DBMA2(D,yp,options,a,b,output,lamStar);
    fprintf('--- %s ---\n',scen{s});
    report('BMA',bv,yp);
    report('DBMA',dv,yp);
    fprintf('\n');
end
end

function report(tag,v,y)
pit = v.cdf_Y(:);
n = numel(pit);
esp = sort(pit); p = (1:n)'/n;
R1 = 2/n*sum(abs(p-esp));
edges = 0:0.1:1;
h = histcounts(pit,edges)'/n;
wid = mean(v.pred(:,end)-v.pred(:,1));
fprintf(['%s  R1=%.5f  meanPIT=%.4f  stdPIT=%.4f  outerWidth=%.1f\n'], ...
    tag,R1,mean(pit),std(pit),wid);
fprintf('  PIT hist [0-.1 ... .9-1]: %s\n',mat2str(h',3));
fprintf('  ECDF at PIT=0.1/0.5/0.9: %.4f / %.4f / %.4f (uniform=0.1/0.5/0.9)\n', ...
    mean(pit<=0.1),mean(pit<=0.5),mean(pit<=0.9));
end

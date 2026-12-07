function margdiag(onlyShape, onlyVar)
% 可选输入：margdiag('gnormal',3) 只处理指定 shape / VAR（用于自检）
% =========================================================================
% margdiag.m  --  Marg Dis Ana 的收敛诊断程序
%
% 依据 Vehtari, Gelman, Simpson, Carpenter & Bürkner (2021),
% "Rank-normalization, folding, and localization: an improved R-hat for
%  assessing convergence of MCMC", Bayesian Analysis 16(2):667-718。
%
% 计算两项 R-hat 与两项 ESS：
%   1) bulk R-hat   : 池化排秩 (rank-normalized) 后的 split R-hat
%   2) folded R-hat : |x - median(x)| 的 rank-normalized split R-hat
%   R-hat 报告值取两者较大者（与论文一致），表中两列各自保留。
%   3) bulk-ESS     : rank-normalized draws 上的 ESS（Geyer 初正 + 初单调截断）
%   4) tail-ESS     : 5% 与 95% 分位数指示函数的 ESS，取两者较小值
%   ESS 上限一律 S*log10(S)，S = 段数*每段长度。
%
% 读取 chains\ 下的 chain_T12000_*.mat（DREAM(ZS) 4 链抽样）；
% loglik（公开口径）= 后 90% 保留样本中 log-posterior 最大的一代（chain 末列），
% 与 MODELAVG_end 重算后的 cal_T12000_*.mat 是同一窗口的 MAP；
% 收敛指标（两个 R-hat、两个 ESS）与点估计统一用这同一个 90% 窗口；
% 结果写 results.xlsx（每行一个抽样文件，按论文 12 组合顺序），
% 参数级明细写 results\diag_params.csv，
% 每个组合一张 trace plot 存 results\。
%
% 口径：剔除前 10% 预热样本（后 90% 参与诊断）。
% =========================================================================

base = fileparts(mfilename('fullpath'));
if isempty(base), base = pwd; end
% 本目录：<Modules and Data3>/DBMA/wjb/Marg Dis Ana
WJB_DIR   = fileparts(base);
DBMA_DIR  = fileparts(WJB_DIR);
DATA3_DIR = fileparts(DBMA_DIR);
% 指标计算模块（相对路径：<DBMA>/modules）
modDir = fullfile(DBMA_DIR,'modules');
if exist(modDir,'dir')
    addpath(modDir);
else
    warning('未找到指标模块目录：%s', modDir);
end
chainDir = fullfile(base,'chains');
resDir   = fullfile(base,'results');
if ~exist(resDir,'dir'), mkdir(resDir); end
xlFile   = fullfile(base,'results.xlsx');
pFile    = fullfile(resDir,'diag_params.csv');

% ---- 组合顺序（与论文 12 组合表一致）--------------------------------
shapeOrder = {'normal','lognormal','gnormal','tnormal','gamma','gev'};

D = dir(fullfile(chainDir,'chain_T12000_*.mat'));
fprintf('发现 %d 个 chain 文件\n', numel(D));

item = struct('file',{},'shape',{},'var',{},'seed',{},'shapeIdx',{},'order',{});
for k = 1:numel(D)
    tok = regexp(D(k).name,'^chain_T12000_(.+)_V(\d)_s(\d+)\.mat$','tokens','once');
    if isempty(tok)
        fprintf('跳过（名称不符）: %s\n', D(k).name); continue
    end
    si = find(strcmp(shapeOrder, tok{1}));
    if isempty(si), si = numel(shapeOrder)+1; end
    item(end+1) = struct('file',D(k).name,'shape',tok{1},'var',str2double(tok{2}), ...
                         'seed',tok{3},'shapeIdx',si,'order',0); %#ok<SAGROW>
end
if isempty(item), error('没有可用的 chain 文件'); end

% ---- 可选过滤（自检用）--------------------------------------------
if nargin >= 1 && ~isempty(onlyShape)
    item = item(strcmp({item.shape}, onlyShape));
    if nargin >= 2 && ~isempty(onlyVar)
        item = item([item.var] == onlyVar);
    end
    if isempty(item), error('过滤后没有文件'); end
    fprintf('过滤模式：%s V%d，共 %d 个文件\n', onlyShape, onlyVar, numel(item));
end

% 排序：先分布顺序，再 VAR，再种子
[~,idx] = sortrows([[item.shapeIdx]', [item.var]']);
item = item(idx);
for k = 1:numel(item), item(k).order = k; end

% ---- 表头（沿用 results.xlsx 原表头，前置文件标题列）---------------
hdr = {'file','order','shape','var','d','T','N','seed', ...
       'max bulkR','max foldR','R<1.01','minESSrank','nESSrank>=400', ...
       'minESStail','minESStail<400','MCSE','loglik'};
data = cell(numel(item), numel(hdr));
cll  = cell(numel(item), 7);   % loglik 对照：MAP90(公开) / cal

fid = fopen(pFile,'w');
fprintf(fid,'file,order,shape,var,d,T,N,seed,p,param,bulkR,foldR,maxR,ESSrank,ESS5,ESS95,ESStail,MCSE,MCSEpct\n');

for k = 1:numel(item)
    it      = item(k);
    chainFn = fullfile(chainDir, it.file);
    tag     = sprintf('T12000_%s_V%d_s%s', it.shape, it.var, it.seed);
    fprintf('\n[%2d/%2d] %s\n', k, numel(item), tag);

    S  = load(chainFn,'chain');
    ch = S.chain; clear S;

    % ---- 指标计算模块：..\DBMA\modules\mcmc_diag_chain.m ----
    % rowsP：d×10（p, bulkR, foldR, maxR, ESSrank, ESS5, ESS95, ESStail, MCSE, MCSEpct）
    % s    ：组合级汇总（d/T/N/burn/Tk/loglikMap/maxBulk/maxFold/nBelow/nEssR/...）
    [rowsP, st] = mcmc_diag_chain(ch);
    dd = st.d; T = st.T; N = st.N; burn = st.burn; Tk = st.Tk;
    loglikMap = st.loglikMap;

    % cal 里若仍是旧口径（后 25% 窗口），并列出来仅作对照，不写入主表
    calFn = fullfile(chainDir, sprintf('cal_T12000_%s_V%d_s%s.mat', it.shape, it.var, it.seed));
    loglikCal = NaN;
    if exist(calFn,'file')
        C = load(calFn,'loglik');
        if isfield(C,'loglik'), loglikCal = C.loglik; end
        clear C;
    end
    cll(k,:) = {it.file, it.order, it.shape, it.var, it.seed, loglikMap, loglikCal};

    % 逐参数明细写 results\diag_params.csv
    for j = 1:dd
        fprintf(fid,'%s,%d,%s,%d,%d,%d,%d,%s,%d,%s,%.4f,%.4f,%.4f,%.1f,%.1f,%.1f,%.1f,%.4f,%.3f\n', ...
            it.file, it.order, it.shape, it.var, dd, T, N, it.seed, j, param_name(j,dd), ...
            rowsP(j,2), rowsP(j,3), rowsP(j,4), rowsP(j,5), rowsP(j,6), rowsP(j,7), rowsP(j,8), ...
            rowsP(j,9), rowsP(j,10));
    end

    % ---- 汇总行（取自模块返回的 s）----
    maxBulk = st.maxBulk;
    maxFold = st.maxFold;
    nBelow  = st.nBelow;
    nEssR   = st.nEssR;
    minEssR = st.minEssR;
    minEssT = st.minEssT;
    mcseMax = st.mcseMax;

    data(k,:) = {it.file, it.order, it.shape, it.var, dd, T, N, it.seed, ...
                 round(maxBulk,4), round(maxFold,4), sprintf('%d/%d',nBelow,dd), ...
                 round(minEssR,1), sprintf('%d/%d',nEssR,dd), ...
                 round(minEssT,1), yesno(minEssT >= 400), ...
                 sprintf('%.2f%%',mcseMax), round(loglikMap,4)};

    fprintf('  d=%d T=%d N=%d | bulkR %.4f  foldR %.4f  | ESSrank %.1f (%d/%d>=400)  ESStail %.1f  | R<1.01 %d/%d | MAP90 %.2f (cal %.2f)\n', ...
        dd, T, N, maxBulk, maxFold, minEssR, nEssR, dd, minEssT, nBelow, dd, loglikMap, loglikCal);

    % ---- trace plot（4 链叠加，前 10% 灰底）----
    make_trace(ch, dd, N, T, burn, rowsP, resDir, tag);

    clear ch rowsP
end
fclose(fid);

% ---- loglik 口径核查表 ----
chkFile = fullfile(resDir,'loglik_map_check.csv');
fid2 = fopen(chkFile,'w');
fprintf(fid2,'file,order,shape,var,seed,loglik_MAP90,loglik_cal,diff_cal_minus_MAP\n');
for k = 1:size(cll,1)
    fprintf(fid2,'%s,%d,%s,%d,%s,%.4f,%.4f,%.4f\n', cll{k,1}, cll{k,2}, cll{k,3}, cll{k,4}, ...
        cll{k,5}, cll{k,6}, cll{k,7}, cll{k,7}-cll{k,6});
end
fclose(fid2);
fprintf('\n已写 %s\n', 'results\loglik_map_check.csv');

% ---- 写 results.xlsx ----
try
    writecell([hdr; data], xlFile, 'Sheet','Sheet1');
    fprintf('\n已写 %s\n', 'results.xlsx');
catch ME
    fprintf('\n写 xlsx 失败: %s\n', ME.message);
end

% ---- 屏幕汇总表 ----
fprintf('\n%-46s %5s %6s %8s %8s %8s %8s %8s\n', ...
    'file','d','maxBulkR','maxFoldR','ESSrank','ESStail','R<1.01','loglik');
for k = 1:size(data,1)
    fprintf('%-46s %5d %8.4f %8.4f %8.1f %8.1f %8s %8.2f\n', data{k,1}, data{k,5}, ...
        data{k,9}, data{k,10}, data{k,12}, data{k,14}, data{k,11}, data{k,17});
end
fprintf('\nMARGDIAG DONE\n');
end

% ======================= 绘图 =========================================
function make_trace(ch, dd, N, T, burn, rowsP, resDir, tag)
fig = figure('Visible','off','Color','w');
nc = 3; nr = ceil(dd/nc);
col = lines(N);
xt  = [1 round(T/2) T];
xtl = {'0','T/2','T'};
for j = 1:dd
    subplot(nr,nc,j); hold on; box on;
    ymin = min(min(ch(:,j,:))); ymax = max(max(ch(:,j,:)));
    if ymax <= ymin, ymax = ymin + 1; end
    patch([1 burn burn 1],[ymin ymin ymax ymax],[0.92 0.92 0.92],'EdgeColor','none');
    for n = 1:N
        plot(1:T, ch(:,j,n), 'LineStyle','none', 'Marker','.', ...
             'MarkerSize',1, 'Color', col(n,:));
    end
    xlim([1 T]); ylim([ymin ymax]);
    set(gca,'XTick',xt,'XTickLabel',xtl,'FontSize',5.5,'TickLength',[0.01 0.01]);
    title(sprintf('p%d  R=%.3f', j, rowsP(j,4)), 'FontSize',7,'FontWeight','normal');
    if j > dd - nc, xlabel('iteration','FontSize',6); end
    if mod(j-1,nc) == 0, ylabel('value','FontSize',6); end
    hold off;
end
set(fig,'PaperUnits','centimeters');
wcm = 20; hcm = max(8, nr*4.2);
set(fig,'PaperSize',[wcm hcm],'PaperPosition',[0 0 wcm hcm]);
outPng = fullfile(resDir, sprintf('trace_%s.png', tag));
try
    exportgraphics(fig, outPng, 'Resolution', 170);
catch
    print(fig, outPng, '-dpng','-r170');
end
close(fig);
fprintf('  图: %s\n', fullfile('results', sprintf('trace_%s.png', tag)));
end

% ======================= 参数名 =======================================
function nm = param_name(j, dd)
if     j <= 9,  nm = sprintf('w%d', j);
elseif j <= 18, nm = sprintf('c%d', j-9);
else            nm = sprintf('tau%d', j-18);
end
if j > dd, nm = sprintf('p%d', j); end
end

function s = yesno(b)
if b, s = '是'; else, s = '否'; end
end

% 底层实现（rank_norm_seg / rhat_split / ess_multi）已移至
% ..\DBMA\modules\mcmc_diag_param.m，随 mcmc_diag_chain 一同调用。

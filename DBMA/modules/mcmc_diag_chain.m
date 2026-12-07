function [rowsP, s] = mcmc_diag_chain(ch, burnFrac)
% MCMC_DIAG_CHAIN  整条抽样数组的全部参数指标 + 组合级汇总
%
%   [rowsP, s] = mcmc_diag_chain(ch)          % 默认剔除前 10% 预热
%   [rowsP, s] = mcmc_diag_chain(ch, 0.25)    % 指定预热比例
%
% 输入
%   ch        T×(d+1)×N 的 DREAM(ZS) 抽样数组，末列为 log-posterior
%   burnFrac  预热比例，默认 0.10（即用后 90% 保留样本）
% 输出
%   rowsP     d×10：p, bulkR, foldR, maxR, ESSrank, ESS5, ESS95, ESStail, MCSE, MCSEpct
%   s         汇总结构：d/T/N/burn/Tk/loglikMap/maxBulk/maxFold/nBelow/nEssR/
%             minEssR/minEssT/mcseMax
%
% 说明
%   与收敛诊断、BMA/DBMA 后处理同窗口：MAP 与全部指标都用后 90% 保留样本。

if nargin < 2 || isempty(burnFrac), burnFrac = 0.10; end

[T, ncol, N] = size(ch);
dd   = ncol - 1;                        % 末列为 log-posterior
burn = floor(burnFrac*T);
keep = (burn+1):T;
Tk   = numel(keep);

% MAP（保留窗口内 log-posterior 最大的一代）
loglikMap = max(ch(keep,end,:),[],'all');

X = permute(ch(keep,1:dd,:), [3 1 2]);  % N×Tk×d

rowsP = zeros(dd,10);
for j = 1:dd
    rowj = mcmc_diag_param(X(:,:,j));
    rowsP(j,:) = [j, rowj];
end

s = struct();
s.d = dd;   s.T = T;   s.N = N;   s.burn = burn;   s.Tk = Tk;
s.loglikMap = loglikMap;
s.maxBulk = max(rowsP(:,2));
s.maxFold = max(rowsP(:,3));
s.nBelow  = sum(rowsP(:,4) < 1.01);
s.minEssR = min(rowsP(:,5));
s.nEssR   = sum(rowsP(:,5) >= 400);
s.minEssT = min(rowsP(:,8));
s.mcseMax = max(rowsP(:,10));
end

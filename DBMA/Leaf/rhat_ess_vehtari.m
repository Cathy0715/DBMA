function D = rhat_ess_vehtari(chains, opts)
%RHAT_ESS_VEHTARI  Rank-normalized split R-hat, folded R-hat, bulk ESS,
%                  tail ESS and MCSE, following Vehtari et al. (2021).
%
%   D = rhat_ess_vehtari(chains)
%   D = rhat_ess_vehtari(chains, opts)
%
%   Self-contained implementation following Vehtari et al. (2021); it does
%   not depend on ess_calc.m / ess_report_wjb.m.
%
% INPUT
%   chains : T x d x M array of MCMC draws (M chains).
%            If the last column holds the log-density, set opts.dropLast=true.
%   opts   : optional struct
%     .keepFrac       keep last fraction of each chain (default 1).
%                     Use 0.90 to match the manuscript figs (last 90%).
%     .dropLast       drop last column, assumed log-density (default false).
%     .antithetic     Vehtari antithetic ESS correction (default true).
%     .rhatThreshold  diagnostic threshold, information only (default 1.01).
%     .essThreshold   diagnostic threshold, information only (default 400).
%
% OUTPUT  (all 1 x d vectors unless noted)
%   .rhat        max(rhat_rank, rhat_fold)   <-- THE R-hat TO REPORT
%   .rhat_rank   rank-normalized split R-hat  (bulk convergence)
%   .rhat_fold   rank-normalized folded split R-hat (tail/scale convergence)
%   .ess_bulk    ESS on rank-normalized draws
%   .ess_tail    min(ESS of 5% indicator, ESS of 95% indicator)
%   .ess_mean    ESS on the ORIGINAL scale (for MCSE of posterior mean)
%   .mcse_mean   MCSE of posterior mean = sd(x)/sqrt(ess_mean)
%   .ess_median  ESS of median indicator
%   .ess_mad     ESS of MAD indicator
%   .S/.nchains/.nperchain/.nparam  sample-size info
%   .pass_rhat/.pass_bulk/.pass_tail  logical pass flags
%
% METHOD (Vehtari, Gelman, Simpson, Carpenter & Buerkner, 2021,
%         Bayesian Analysis 16(2):667-718)
%   1) Split each of M chains into two halves  ->  Ms = 2M chains.
%   2) Rank-normalize pooled draws with Blom offset:
%        z = Phi^-1( (r - 3/8) / (S + 1/4) ),  r = average rank (ties kept).
%   3) split-R-hat on z (Eqs. 1-4):
%        B = N/(M-1) sum_m (mean_m - mean)^2 ; W = mean_m s_m^2
%        var+ = (N-1)/N W + B/N ; Rhat = sqrt(var+/W)
%   4) Folded R-hat: zeta = |x - median(x)|, rank-normalize, split-R-hat;
%      report max(rank Rhat, folded Rhat) (Eq. 15, Sec. 4.2).
%   5) bulk-ESS: ESS on rank-normalized draws (Sec. 4.1).
%   6) tail-ESS: ESS of indicator I(x <= q_0.05) and I(x <= q_0.95),
%      each rank-normalized; take the minimum (Eq. 16, Sec. 4.3).
%   7) ESS core: FFT autocovariance (divisor N), multi-chain rho (Eq. 10),
%      Geyer initial-positive + initial-monotone truncation (Eqs. 11-13),
%      antithetic correction and upper bound S*log10(S).
%
% SEE ALSO run_R2_diagnostics, make_diagnostic_plots, validate_vehtari.

if nargin < 1 || isempty(chains)
    error('rhat_ess_vehtari:needChains', 'Provide chains (T x d x M).');
end
if nargin < 2 || isempty(opts), opts = struct(); end

def = struct('keepFrac', 1, 'dropLast', false, 'antithetic', true, ...
             'rhatThreshold', 1.01, 'essThreshold', 400);
fld = fieldnames(def);
for i = 1:numel(fld)
    if ~isfield(opts, fld{i}), opts.(fld{i}) = def.(fld{i}); end
end

if ndims(chains) ~= 3
    error('rhat_ess_vehtari:badShape', 'chains must be T x d x M.');
end
[T, d1, M] = size(chains);
if M < 2
    error('rhat_ess_vehtari:tooFewChains', 'Need at least 2 chains (prefer 4).');
end

if opts.dropLast
    d = d1 - 1;
    X = chains(:, 1:d, :);
else
    d = d1;
    X = chains;
end
if opts.keepFrac < 1
    nk = max(4, floor(T * opts.keepFrac));
    X = X(T-nk+1:T, :, :);
    T = nk;
end

half = floor(T/2);
Ms   = 2*M;
S    = half * Ms;

% ---- split chains: Xs(:,:,2m-1) = first half, Xs(:,:,2m) = second half ----
Xs = zeros(half, d, Ms);
for m = 1:M
    Xs(:,:,2*m-1) = X(1:half,:,m);
    Xs(:,:,2*m)   = X(T-half+1:T,:,m);
end

rhat_rank = zeros(1,d);  rhat_fold = zeros(1,d);
ess_bulk  = zeros(1,d);  ess_tail  = zeros(1,d);
ess_mean  = zeros(1,d);  mcse_mean = zeros(1,d);
ess_median = zeros(1,d); ess_mad  = zeros(1,d);

for j = 1:d
    x = reshape(Xs(:,j,:), half, Ms);
    if any(isnan(x(:)))
        error('rhat_ess_vehtari:NaN', 'NaN found in parameter %d.', j);
    end

    % (2)+(3): rank-normalized split R-hat and bulk ESS
    z = reshape(ranknorm(x(:)), half, Ms);
    rhat_rank(j) = split_rhat(z);
    ess_bulk(j)  = ess_geyer(z, opts.antithetic);

    % (4): folded split R-hat
    med = quantile_fast(x(:), 0.5);
    fz  = reshape(ranknorm(abs(x - med)), half, Ms);
    rhat_fold(j) = split_rhat(fz);

    % (6): tail ESS = min(ESS of 5% and 95% indicators)
    qs = quantile_fast(x(:), [0.05 0.95]);
    i5  = reshape(ranknorm(double(x(:) <= qs(1))), half, Ms);
    i95 = reshape(ranknorm(double(x(:) <= qs(2))), half, Ms);
    ess_tail(j) = min(ess_geyer(i5, opts.antithetic), ...
                      ess_geyer(i95, opts.antithetic));

    % median / MAD efficiency (Eqs. 17-18), useful when mean is unstable
    ess_median(j) = ess_geyer(reshape(ranknorm(double(x(:) <= med)), half, Ms), ...
                              opts.antithetic);
    fmed = quantile_fast(abs(x(:) - med), 0.5);
    ess_mad(j) = ess_geyer(reshape(ranknorm(double(abs(x(:)-med) <= fmed)), half, Ms), ...
                           opts.antithetic);

    % original-scale ESS -> MCSE of the mean
    em = ess_geyer(x, opts.antithetic);
    ess_mean(j)  = em;
    mcse_mean(j) = std(x(:), 0) / sqrt(max(em, realmin));
end

D = struct();
D.rhat       = max(rhat_rank, rhat_fold);
D.rhat_rank  = rhat_rank;
D.rhat_fold  = rhat_fold;
D.ess_bulk   = ess_bulk;
D.ess_tail   = ess_tail;
D.ess_mean   = ess_mean;
D.mcse_mean  = mcse_mean;
D.ess_median = ess_median;
D.ess_mad    = ess_mad;
D.S          = S;
D.nchains    = Ms;
D.nperchain  = half;
D.nparam     = d;
D.opts       = opts;
D.pass_rhat  = D.rhat      <  opts.rhatThreshold;
D.pass_bulk  = D.ess_bulk  >= opts.essThreshold;
D.pass_tail  = D.ess_tail  >= opts.essThreshold;
end

%% ------------------------------------------------------------------------
function r = split_rhat(z)
%SPLIT_RHAT Eqs. (1)-(4) on already-split chains z (N x M).
[N, M] = size(z);
cm = mean(z, 1);
grand = mean(cm);
B = N/(M-1) * sum((cm - grand).^2);
W = mean(var(z, 0, 1));
if W <= 0
    r = 1;
    return;
end
varp = (N-1)/N * W + B/N;
r = sqrt(varp / W);
end

%% ------------------------------------------------------------------------
function z = ranknorm(v)
%RANKNORM Blom rank-normalization, Eq. (14); average ranks for ties.
v = v(:);
S = numel(v);
[sv, idx] = sort(v);
start = [true; diff(sv) ~= 0];
gstart = find(start);
gend   = [gstart(2:end)-1; S];
cnt    = gend - gstart + 1;
mid    = (gstart + gend) / 2;
rr     = repelem(mid, cnt);
r      = zeros(S,1);
r(idx) = rr;
p = (r - 3/8) / (S + 1/4);
z = sqrt(2) * erfinv(2*p - 1);
end

%% ------------------------------------------------------------------------
function q = quantile_fast(v, ps)
%QUANTILE_FAST Linear-interpolation quantiles, no Statistics Toolbox.
v = sort(v(:));
n = numel(v);
pos = 1 + (n-1)*ps(:);
lo = max(1, floor(pos));
hi = min(n, ceil(pos));
w  = pos - lo;
q  = v(lo) + w .* (v(hi) - v(lo));
end

%% ------------------------------------------------------------------------
function e = ess_geyer(x, antithetic)
%ESS_GEYER Eqs. (10)-(13): FFT autocov, multi-chain rho, Geyer IPMS.
% x : N x M chains (already split and, where needed, rank-normalized).
[N, M] = size(x);
S = N*M;
cm = mean(x, 1);
cv = var(x, 0, 1);              % unbiased s_m^2
W  = mean(cv);
B  = N/(M-1) * sum((cm - mean(cm)).^2);
varp = (N-1)/N * W + B/N;
if ~(varp > 0) || ~(W > 0)
    e = S;
    return;
end

% FFT autocovariance: divisor N (biased, as recommended in Sec. 3.2),
% then rescale by N/(N-1) so c_m(0) = s_m^2 (unbiased).
nfft = 2^nextpow2(2*N);
sumc = zeros(N,1);
for m = 1:M
    y = x(:,m) - cm(m);
    F = fft(y, nfft);
    ac = real(ifft(F .* conj(F), nfft));
    ac = ac(1:N) / N;
    sumc = sumc + ac * (N/(N-1));
end
rho = zeros(N,1);
rho(1) = 1;
rho(2:end) = 1 - (W - sumc(2:end)/M) / varp;

% Geyer initial positive + initial monotone sequence
npair = floor((N-1)/2);
if npair < 1
    e = S;
    return;
end
P = rho(1:2:2*npair-1) + rho(2:2:2*npair);   % P_k = rho_2k + rho_2k+1
bad = find(P <= 0, 1, 'first');
if isempty(bad), kk = npair; else, kk = bad - 1; end

if kk < 1
    tau = 1;
else
    P = P(1:kk);
    for k = 2:kk
        if P(k) > P(k-1), P(k) = P(k-1); end
    end
    tau = -1 + 2*sum(P);
    % Antithetic correction (Sec. 3.2): average odd-lag and next-even-lag
    % truncation.  tau_even = tau_odd + 2*rho_{2kk}; average = tau + rho_{2kk}.
    if antithetic && kk < npair
        tau = tau + rho(2*kk+1);
    end
end
tau = max(tau, 1);
e = min(S/tau, S*log10(max(S,10)));
end

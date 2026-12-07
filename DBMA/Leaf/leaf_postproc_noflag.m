function output = leaf_postproc_noflag(method, D, y, options, output)
% leaf_postproc_noflag  Numerical postprocessing for BMA (no figures).
%
% With options.postproc='no', MODELAVG_end already gives: ML, loglik, Ye,
% R2, RMSE, KGE, R (all computed before its early return). It skips the block
% at lines 142-157: BMA_quantile_cal -> pred/pdf_Y/cdf_Y, BMA_score ->
% scoring rules, and coverage/spread; postplot_wjb1 then adds HH/alpha1.
%
% This function adds only those numeric fields:
%   pred, pdf_Y, cdf_Y, scoring fields (mQS/mLSS/...), coverage, spread,
%   alpha1, HH -- same formulas as MODELAVG_end / postplot_wjb1.
% Inputs : method,D,y,options,output   (output from MODELAVG_T12000_N4 with
%                                       options.postproc='no')
% Output : output  augmented with the fields above.

beta_opt = output.ML;

% --- quantiles + mixture pdf/cdf (MODELAVG_end 146-147) -------------------
[output.pred, output.pdf_Y, output.cdf_Y] = BMA_quantile_cal(beta_opt, D, y, options);

% --- scoring rules (MODELAVG_end 149) -------------------------------------
output = BMA_score(beta_opt, D, y, options, output);

% --- coverage & spread (MODELAVG_end 152-157) -----------------------------
na = numel(options.alpha);
for i = 1:2*na
    output.coverage(1,i) = 100*sum( (output.pred(:,i) < y) & ...
        (y < output.pred(:,2*na-(i-1))) )/numel(y);
    output.spread(1,i) = mean(output.pred(:,2*na-(i-1)) - output.pred(:,i),'omitnan');
end

% --- alpha1 / HH (postplot_wjb1 106-115), no figures ----------------------
output = add_pp_fields_noflag(output, y);
end

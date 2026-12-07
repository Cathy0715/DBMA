function rlbl = COPBMA_rlbl(cdf_y)
%% %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%% %%
%% Reliability of forecast distribution, after Renard/Vrugt              %%
%%                                                                       %%
%% SYNOPSIS: rlbl = COPBMA_rlbl(cdf_y)                                   %%
%% %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%% %%

n = numel(cdf_y);
eCDF = sort(cdf_y(:));
uCDF = (1:n)'./n;
rlbl = 2/n * sum(abs(uCDF - eCDF));

end

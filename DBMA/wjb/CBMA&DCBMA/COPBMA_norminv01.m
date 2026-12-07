function z = COPBMA_norminv01(u)
%% %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%% %%
%% Standard normal inverse CDF without Statistics Toolbox dependency     %%
%%                                                                       %%
%% SYNOPSIS: z = COPBMA_norminv01(u)                                     %%
%% %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%% %%

u = min(max(u, 1e-10), 1-1e-10);
z = -sqrt(2) * erfcinv(2*u);

end

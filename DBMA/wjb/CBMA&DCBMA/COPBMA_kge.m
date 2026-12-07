function KGE = COPBMA_kge(Yobs,Ysim)
%% %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%% %%
%% Kling-Gupta efficiency, same formulation as MODELAVG compKGE          %%
%%                                                                       %%
%% SYNOPSIS: KGE = COPBMA_kge(Yobs,Ysim)                                 %%
%% %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%% %%

m_X = mean(Ysim);
s_X = std(Ysim);
m_Y = mean(Yobs);
s_Y = std(Yobs);

alfa = m_X/m_Y;
beta = s_X/s_Y;
m_XY = mean(Ysim.*Yobs);
r = (m_XY - m_X*m_Y)/(s_X*s_Y);
term = 3 + alfa^2 + beta^2 + r^2 - 2 * (alfa + beta + r);
KGE = 1 - sqrt(term);

end

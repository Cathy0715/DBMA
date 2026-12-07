function output = add_pp_fields_noflag(output, y)
% add_pp_fields_noflag  Add the two scalar fields that postplot_wjb1 assigns,
% without opening a figure.
%
% Same formulas as postplot_wjb1.m (112-115):
%   PER2=output.cdf_Y; [PER1]=RankP(y);
%   PPA=sort(PER1); PPB=sort(PER2);
%   alpha1=1-2*sum(abs(PPA-PPB))/length(PPA);
%   HH = kstest(PPB,[PPB,unifcdf(PPB)],0.05);
%
% Inputs : output  struct with cdf_Y (n x 1)
%          y       verification discharge vector (n x 1)
% Output : output  with .alpha1 and .HH added

PER2 = output.cdf_Y;
[PER1] = RankP(y);
PPA = sort(PER1); PPB = sort(PER2);
output.alpha1 = 1 - 2*sum(abs(PPA-PPB))/length(PPA);
[HH,~] = kstest(PPB, [PPB, unifcdf(PPB)], 0.05);
output.HH = HH(1,1);
end

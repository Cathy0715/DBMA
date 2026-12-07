function f = open_drawheat_fig()
% OPEN_DRAWHEAT_FIG  Open DrawHeat_WDB_full.fig reliably.
%
%   f = open_drawheat_fig()
%
% Your MATLAB search path contains an old compatibility strmatch.m under
%   ../../../postprocessing/
% which shadows the built-in strmatch.  OPENFIG calls MOVEGUI -> STRMATCH and
% fails with "cell 类型不支持 ==".  This function uses HGLOAD instead, which
% loads the figure without going through that broken chain, then makes it
% visible.  The .fig file itself is valid.

HERE = fileparts(mfilename('fullpath'));
FIGF = fullfile(HERE,'heatmaps_drawheat','DrawHeat_WDB_full.fig');

if exist(FIGF,'file') ~= 2
    error('open_drawheat_fig:missing','fig file not found: %s',FIGF);
end

f = hgload(FIGF);          % bypasses openfig / movegui / strmatch
set(f,'Visible','on');
drawnow;
end

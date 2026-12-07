function KGE = compKGE_annual(Yobs, Ysim, yearVec)
%COMPKGE_ANNUAL  Yearly-averaged Kling-Gupta efficiency.
%
%   KGE = compKGE_annual(Yobs, Ysim, yearVec)
%
%   Computes KGE separately for each year (the correlation, standard-
%   deviation ratio and mean ratio are all formed from that year's data),
%   then returns the arithmetic mean of the yearly KGE values.  This is the
%   same aggregation convention used for NSE / REP / REV in ErrAna1-based
%   evaluation, and matches the original (WJB) KGE definition.
%
%   yearVec must be the same length as Yobs/Ysim and hold a numeric year
%   label (e.g. 2005, 2006, ...).  Years are taken in ascending order; only
%   years with a finite KGE contribute to the mean.

Yobs = Yobs(:);
Ysim = Ysim(:);
yearVec = yearVec(:);
ok = isfinite(Yobs) & isfinite(Ysim) & isfinite(yearVec);
Yobs = Yobs(ok);  Ysim = Ysim(ok);  yearVec = yearVec(ok);

yrs = unique(yearVec);
kv = zeros(numel(yrs),1);
for q = 1:numel(yrs)
    m = (yearVec == yrs(q));
    yo = Yobs(m);  ys = Ysim(m);
    if numel(yo) < 2, kv(q) = NaN; continue; end
    mo = mean(yo);  ms = mean(ys);
    so = std(yo);   ss = std(ys);
    if so == 0 || ss == 0, kv(q) = NaN; continue; end
    r = (mean(ys.*yo) - ms*mo) / (ss*so);
    alfa = ms/mo;   beta = ss/so;
    kv(q) = 1 - sqrt((r-1)^2 + (alfa-1)^2 + (beta-1)^2);
end
kv = kv(isfinite(kv));
if isempty(kv)
    KGE = NaN;
else
    KGE = mean(kv);
end
end

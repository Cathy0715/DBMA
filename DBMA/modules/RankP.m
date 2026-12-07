function [P] = RankP(X)  

% CALCULATE THE THEORETICAL CDF OF UNIFORM DISTRIBUTION

[X1,ID1]=sort(X);
for i=1:length(X1)
    P(ID1(i),1)=i/(length(X1));
end
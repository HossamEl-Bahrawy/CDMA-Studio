function [hat,bits,scores] = cdma_receive(r,f)
%CDMA_RECEIVE This branch has no access to the propagation delays.
assert(isrow(r) && numel(r)==f.capture && isreal(r));
scores=pilotSearch(r(1:f.A+max(f.grid)),f);
[~,peak]=max(abs(scores),[],2);
hat=reshape(f.grid(peak),1,[]);
bits=cdma_detect(r,f,hat);
end

function scores=pilotSearch(prefix,f)
% One energy-normalized matched filter for each template and trial lag.
scores=zeros(f.K,numel(f.grid));
for j=1:numel(f.grid)
    win=prefix(f.grid(j)+(1:f.A));
    scores(:,j)=(f.pilot*win.')/f.A;
end
end

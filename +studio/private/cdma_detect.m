function [bits,soft] = cdma_detect(r,f,lag)
%CDMA_DETECT Read the data relative to the start of the complete capture.
assert(numel(r)==f.capture && isequal(size(lag),[1 f.K]) && all(ismember(lag,f.grid)));
soft=zeros(f.K,f.N);
for k=1:f.K
    start=f.A+f.G+lag(k)+1;
    last=start+f.Q-1;
    assert(start>f.A+max(f.grid) && last<=numel(r),'Data window exceeds bounds.');
    chips=reshape(r(start:last),f.L,f.N);
    soft(k,:)=(f.code(k,:)*chips)/f.L;
end
bits=double(soft>=0);
end

function chips = cdma_spread(signs,C)
%CDMA_SPREAD Each row is a user. One contiguous code period per symbol.
assert(size(signs,1)==size(C,1) && all(abs(signs(:))==1));
chips=zeros(size(C,1),size(C,2)*size(signs,2));
for k=1:size(C,1)
    chips(k,:)=kron(signs(k,:),C(k,:));
end
end

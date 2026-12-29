function y = cdma_channel(tx,tau,capture)
%CDMA_CHANNEL Apply each offset to a whole row, then add the delayed rows.
% No wraparound. Retain the tail for the largest trial lag.
[K,F]=size(tx);
validateattributes(tau,{'double'},{'row','numel',K,'nonnegative','integer','finite'});
assert(capture>=F+max(tau),'Capture truncates at least one user.');
y=zeros(1,capture);
for k=1:K
    ii=tau(k)+(1:F);
    y(ii)=y(ii)+tx(k,:);
end
end

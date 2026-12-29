

function spreadSignals = spread_cdma_symbols(bpskSymbols, C)
% Generic synchronous DS-CDMA spreading for +/-1 user codes.
% bpskSymbols: K x Nbits; C: K x SF; output: K x Nbits x SF.
narginchk(2,2);
validateattributes(bpskSymbols, {'numeric'}, {'2d','nonempty'});
validateattributes(C, {'numeric'}, {'2d','nonempty'});
if any(~ismember(bpskSymbols(:),[-1 1]))
    error('BPSK symbols must contain only -1 and +1.');
end
if any(~ismember(C(:),[-1 1]))
    error('Codes must contain only -1 and +1.');
end
[K,Nbits]=size(bpskSymbols);
[Kc,SF]=size(C);
if K~=Kc
    error('Number of code rows must equal number of users.');
end
spreadSignals=zeros(K,Nbits,SF);
for k=1:K
    spreadSignals(k,:,:)=reshape(bpskSymbols(k,:),1,Nbits,1).*reshape(C(k,:),1,1,SF);
end
end
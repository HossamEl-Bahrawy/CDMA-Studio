function [tx,bits] = cdma_transmit(f,s)
%CDMA_TRANSMIT Draw one complete frame per user, with actual silent chips.
bits=randi(s,[0 1],f.K,f.N);
payload=cdma_spread(2*bits-1,f.code);
tx=[f.pilot zeros(f.K,f.G) payload];
assert(isequal(size(tx),[f.K f.F]));
end

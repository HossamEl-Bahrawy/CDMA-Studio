function Z = despread_cdma_signal_new(Y,C)

if ~isnumeric(Y) || isempty(Y)
    error('Y must be a non-empty numeric matrix.');
end

if ~isnumeric(C) || isempty(C)
    error('C must be a non-empty numeric matrix.');
end

if size(Y,2) ~= size(C,2)
    error('Chip dimensions must match.');
end

K = size(C,1);
Nbits = size(Y,1);
SF = size(Y,2);

Z = zeros(K,Nbits);

for k = 1:K
    for n = 1:Nbits
        Z(k,n) = sum(Y(n,:).*C(k,:))/SF;
    end
end

end
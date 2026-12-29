

function [soft,detected,ber,nerr] = recover_data_aided_users(rx,C,tau,Nbits,SF,data)
% Recover payload using estimated per-user delays from C3.
% No pilot symbols are present in this experiment.
K = size(C,1);
rx = rx(:).';
tau = tau(:).';
if numel(tau) ~= K || size(C,2) ~= SF
    error('Inconsistent code/delay dimensions.');
end
if ~isequal(size(data),[K Nbits])
    error('data must be K x Nbits.');
end

soft = zeros(K,Nbits);
detected = zeros(K,Nbits);
ber = zeros(1,K);
nerr = zeros(1,K);

for k = 1:K
    for b = 1:Nbits
        first = tau(k) + (b-1)*SF + 1;
        last = first + SF - 1;
        if last > numel(rx)
            error('Insufficient chips for user %d, bit %d.',k,b);
        end
        chips = rx(first:last);
        soft(k,b) = sum(chips .* C(k,:)) / SF;
        detected(k,b) = soft(k,b) >= 0; % 0 -> -1, 1 -> +1
    end
    nerr(k) = sum(detected(k,:) ~= data(k,:));
    ber(k) = nerr(k)/Nbits;
end
end
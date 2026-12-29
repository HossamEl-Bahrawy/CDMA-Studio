

function [rx, delayedUsers] = apply_independent_user_delays(spreadSignal, delays)
% Apply independent nonnegative integer-chip delays to K users.
% spreadSignal: K x Nbits x SF. rx: summed composite chip stream.
[K,Nbits,SF] = size(spreadSignal);
if numel(delays) ~= K, error('One delay is required per user.'); end
delays = delays(:).';
if any(delays < 0) || any(delays ~= floor(delays)), error('Delays must be nonnegative integers.'); end
L = Nbits*SF; totalL = L + max(delays);
delayedUsers = zeros(K,totalL);
for k = 1:K
    u = reshape(squeeze(spreadSignal(k,:,:)).',1,[]);
    ix = delays(k)+1;
    delayedUsers(k,ix:ix+L-1) = u;
end
rx = sum(delayedUsers,1);
end
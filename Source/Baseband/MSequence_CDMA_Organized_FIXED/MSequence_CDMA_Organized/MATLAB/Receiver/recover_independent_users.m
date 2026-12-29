

function [soft,detected,ber,nerr] = recover_independent_users(rx,C,tau,N,SF,bits)
% Per-user SF-chip correlator using each user's estimated integer-chip delay.
K=size(C,1); rx=rx(:).'; tau=tau(:).';
if numel(tau)~=K || size(C,2)~=SF || ~isequal(size(bits),[K N])
 error('Inconsistent dimensions for rx, codes, delays, or original bits.');
end
soft=zeros(K,N); detected=zeros(K,N); ber=zeros(1,K); nerr=zeros(1,K);
for k=1:K
 for b=1:N
  a=tau(k)+(b-1)*SF+1; z=a+SF-1;
  if z>numel(rx), error('Not enough received chips for user %d bit %d.',k,b); end
  soft(k,b)=sum(rx(a:z).*C(k,:))/SF;
  detected(k,b)=soft(k,b)>=0; % project BPSK mapping: 0 -> -1, 1 -> +1
 end
 nerr(k)=sum(detected(k,:)~=bits(k,:)); ber(k)=nerr(k)/N;
end
end
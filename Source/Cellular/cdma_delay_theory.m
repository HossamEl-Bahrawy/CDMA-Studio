function T=cdma_delay_theory(R)
%CDMA_DELAY_THEORY Optional exact mean BER with known integer delays.
% Condition on the desired sign +1 (BPSK symmetry). Enumerate every
% interfering sign combination that can enter this user's data window.
C=R.Hybrid; p=R.settings; N=p.bits; db=p.testDB(:);
[K,L]=size(C);
assert(K==3 && N>=3 && p.guard>=max(p.delays) && max(p.delays)<L);
g=10.^(db/10); single=.5*erfc(sqrt(g));
delayed=prediction(C,p.delays,N,g);
control=prediction(C,zeros(1,K),N,g);
assert(max(abs(control-single),[],'all')<1e-12);
T=table(db,single,delayed(:,1),delayed(:,2),delayed(:,3),mean(delayed,2),...
    'VariableNames',{'EbN0dB','IsolatedBPSK','KnownUser1','KnownUser2','KnownUser3','KnownTheory'});
disp(T);
writetable(T,fullfile(R.output,'theory.csv'));
end

function value=prediction(C,tau,N,g)
[K,L]=size(C); value=zeros(numel(g),K);
% First and last bits have a guard or capture padding on one side.
pos=[1 2 N]; weights=[1 N-2 1]/N;
for k=1:K
    for h=1:3
        c=[];
        for u=setdiff(1:K,k)
            t=(0:L-1)+tau(k)-tau(u);
            block=floor(t/L);
            for shift=unique(block)
                if pos(h)+shift<1 || pos(h)+shift>N, continue; end
                i=block==shift;
                c(end+1,1)=C(k,i)*C(u,mod(t(i),L)+1).'/L; %#ok<AGROW>
            end
        end
        signs=2*(dec2bin(0:2^numel(c)-1,numel(c))-'0')-1;
        margins=1+signs*c;
        value(:,k)=value(:,k)+weights(h)*mean(.5*erfc(sqrt(g)*margins.'),2);
    end
end
end

function check_order()
% Recompute all projections at three thread counts without using saved rx values as inputs.
orig=load('Source/OriginalBands/Band_Results/CDMA_Bands.mat','R');
p=orig.R.settings;
prev=maxNumCompThreads;cl=onCleanup(@()maxNumCompThreads(prev));
for n=[1 2 6]
    maxNumCompThreads(n);
    for q=1:2
        for b=1:2
            item=orig.R.rf(q,b);
            L=numel(item.txChips);Rc=L*p.Rb;fc=p.fcHz(b);
            t=(0:round(p.rfFs/Rc)-1)/p.rfFs;
            rx=zeros(1,L);
            for j=1:L
                phase=2*pi*mod((j-1)*fc/Rc,1);
                lo=sqrt(2)*cos(2*pi*fc*t+phase);
                rx(j)=studio.rfDot(item.txChips(j)*lo,lo)/studio.rfDot(lo,lo);
            end
            assert(isequal(rx,item.rxChips))
            fprintf('PASS %d threads, %d chips, %.2f MHz, max delta %g\n',n,L,fc/1e6,max(abs(rx-item.rxChips)));
        end
    end
end
end

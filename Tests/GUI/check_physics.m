function check_physics(d)
% Independent checks use full arrays. Waveform views may use smaller windows.
get=@(n) studio.read(d,n);
for family=["Walsh" "M-sequence" "Gold" "Hybrid"]
    s=studio.chain(d,family,3);
    [K,L]=size(s.C);
    assert(K==3 && all(abs(s.C)==1,'all'));
    assert(isequal(s.bpsk,2*s.bits-1))
    assert(isequal(s.clean,reshape(s.C.'*s.bpsk,1,[])));
    assert(isequal(s.rx,s.clean));
    z=s.C*reshape(s.rx,L,[])/L;
    assert(max(abs(s.soft-z),[],'all')<1e-12)
    assert(isequal(double(z>=0),s.hard)&&isequal(s.hard,s.bits));
    fprintf('%s clean %d bits, length %d, zero errors\n',family,numel(s.bits),L);
    switch family
        case 'Walsh'
            assert(isequal(s.C*s.C',L*eye(K)))
        case 'Gold'
            q=get('Gold_Code_Validation_Output');
            assert(isequal(q.C,s.C)&&isequal(sort(unique(q.crossCorrM(:))),[-9;-1;7]));
            q=get('Gold_Equal_EbN0_Comparison_Output');
            assert(isequal(logical(q.familyPreferredPairStatus),[true false true]))
        case 'M-sequence'
            v=s.C(1,:);
            assert(all(arrayfun(@(k)dot(v,circshift(v,k)),1:L-1)==-1))
            assert(isequal(s.C*s.C',(L+1)*eye(K)-ones(K)));
        case 'Hybrid'
            h=get('Hybrid_TX_H3');
            for u=1:K
                assert(isequal(kron(h.codeInfo.walshCodes(u,:),h.codeInfo.goldCodes(u,:)),s.C(u,:)))
            end
            assert(isequal(s.C*s.C',L*eye(K)))
    end
end
w=get('Performance_Analysis_Results');
assert(max(abs(w.EbN0_dB-(w.SNR_values+10*log10(w.SF/(2*w.K)))))<1e-12)
assert(max(abs(w.BER_theory-.5*erfc(sqrt(10.^(w.EbN0_dB/10)))))<1e-12);
assert(isequal(w.BER_overall,w.totalBitErrors/(w.Nbits*w.K)));
for f=["hybrid" "walsh"]
    t=get(f+"_passband");
    assert(t.chipRate==size(t.codes,2)*t.bitRate && t.carrierHz==2*t.chipRate)
    assert(t.sampleRateHz==32*t.chipRate && t.BER==0 && t.maxChipError<1e-10)
    lo=sqrt(2)*cos(2*pi*(0:31)*t.carrierHz/t.sampleRateHz);
    assert(max(abs(t.waveform(1:32)-lo*t.txChips(1)))<1e-12);
    assert(max(abs(t.rxChips-t.txChips))<1e-10);
end
a=get('CDMA_Bands'); r=a.R; p=r.settings; T=r.linkBudget;
assert(isequal(p.fcHz,[1842500000;3500010000]));
nlos=13.54+39.08*log10(hypot(T.DistanceM,23.5))+20*log10(T.CarrierMHz/1000);
assert(max(abs(nlos-T.PathLossDB))<1e-10);
assert(max(abs(T.RxPerUserDBm-(p.eirpDBm-T.PathLossDB)))<1e-12);
assert(max(abs(T.EbN0dB-(T.RxPerUserDBm-10*log10(1.380649e-23*p.temperatureK*1000*p.Rb)-p.noiseFigureDB)))<1e-10);
assert(all(r.rfCheck.MaxChipError<1e-9)&&all(r.rfCheck.BitErrorsInFirstSymbol==0));
assert(all(r.checks.clean.EstimatedErrors==0));
F=r.frames; A=F.acquisition; B=F.ber; D=F.trials;
assert(isequal(D.EstimatedLag-D.TrueLag,D.ErrorChips));
assert(max(abs(D.NoiseVariance-62./10.^(D.EbN0dB/10)))<1e-10)
assert(all(abs(F.noise.MeasuredMeanSquare./F.noise.Variance-1)<.03))
for i=1:height(B)
    m=D.PilotSymbols==B.PilotSymbols(i)&D.EbN0dB==B.EbN0dB(i);
    assert(A.AllSuccess(i)==mean(D.AllCorrect(m)));
    assert(A.RMSEAll(i)==sqrt(mean(D.ErrorChips(m).^2)));
    assert(B.EstimatedBER(i)==sum(D.EstimatedErrors(m))/sum(D.Bits(m)));
    assert(B.KnownBER(i)==sum(D.KnownErrors(m))/sum(D.Bits(m)));
end
e=F.example;
[~,peak]=max(abs(e.scores),[],2);
assert(isequal(e.hat,e.format.grid(peak)));
assert(all(e.tx(:,e.format.A+(1:p.guard))==0,'all'));
assert(abs(mean((e.received-e.clean).^2)/e.variance-1)<.03)
fprintf('RF carriers %.5g & %.6g MHz, max chip error %.4g, %d frame/user trials, %.6g BER at -10 dB P128\n',p.fcHz/1e6,max(r.rfCheck.MaxChipError),height(D),B.EstimatedBER(1))
end
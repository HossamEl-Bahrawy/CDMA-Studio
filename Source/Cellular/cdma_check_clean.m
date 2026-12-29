function D = cdma_check_clean(C,W,p,out)
%CDMA_CHECK_CLEAN Stop on any violation before running an AWGN experiment.
s=RandStream('mt19937ar','Seed',p.seedClean);
assert(isequal(p.delays,[0 7 15]) && isequal(p.lags,0:24) && p.guard==24);
assert(isequal(size(C),[3 124]) && p.bits==1000 && isequal(p.pilots,[128 256]));
fprintf('\nTEST 1   Complete frames and absolute one-based chip indices\n');
br=[]; checks=[];
for P=p.pilots
    f=cdma_format(C,W,P,p.bits,p.guard,p.lags);
    [tx,b]=cdma_transmit(f,s);
    assert(isequal(size(tx),[3 P*124+24+124000]));
    assert(f.A==124*P && f.Q==124000 && f.capture==f.F+24);
    assert(all(tx(:,f.A+(1:24))==0,'all') && all(sum(tx.^2,2)==f.A+f.Q));
    for k=1:f.K
        pre=reshape(tx(k,1:f.A),f.L,[]);
        post=reshape(tx(k,f.A+f.G+1:end),f.L,[]);
        % Independently check every chip against row-by-column products.
        assert(isequal(pre,C(k,:).'*repmat(W(k,:),1,P/4)));
        assert(isequal(post,C(k,:).'*(2*b(k,:)-1)));
        d=p.delays(k);
        br=[br; P k d f.A f.G f.Q f.F f.capture d+[1 f.A f.A+1 f.A+f.G f.A+f.G+1 f.F]]; %#ok<AGROW>
    end
    for d=f.grid
        assert(d+f.A<f.A+f.G+1 && f.A+f.G+1+d>f.A+max(p.delays));
        assert(f.A+f.G+d+f.Q<=f.capture);
    end
    fprintf('P=%d  tx=%dx%d  pilot 1..%d  guard %d..%d  data %d..%d  capture 1x%d\n',...
        P,size(tx,1),f.F,f.A,f.A+1,f.A+f.G,f.A+f.G+1,f.F,f.capture);
end
D.boundaries=array2table(br,'VariableNames',{'PilotSymbols','User','Delay','PilotChips',...
    'GuardChips','DataChips','FrameChips','CaptureChips','PilotFirst','PilotLast',...
    'GuardFirst','GuardLast','DataFirst','DataLast'});
disp(D.boundaries(:,[1:3 9:14]));
writetable(D.boundaries,fullfile(out,'boundaries.csv'));
fprintf('TEST 1 completed. Order, lengths, chip values and all 25 candidate windows verified.\n');
for stage=2:3
    fprintf('\nTEST %d   Noiseless recovery\n',stage);
    for P=p.pilots
        if stage==2
            ids=3; cases=[p.delays(3);max(p.lags)];
        else
            ids=1:3; cases=p.delays;
        end
        f=cdma_format(C(ids,:),W(ids,:),P,p.bits,p.guard,p.lags);
        for j=1:size(cases,1)
            tau=cases(j,:);
            [tx,b]=cdma_transmit(f,s);
            y=cdma_channel(tx,tau,f.capture);
            % Independent shifted-matrix reference and sample-level checks.
            shifted=zeros(f.K,f.capture);
            for k=1:f.K
                shifted(k,:)=[zeros(1,tau(k)) tx(k,:) zeros(1,f.capture-f.F-tau(k))];
            end
            assert(isequal(y,sum(shifted,1)));
            gap=f.A+max(tau)+1:f.A+f.G+min(tau);
            assert(all(y(gap)==0) && (stage~=3 || numel(gap)==9));
            [hat,estimated,sc]=cdma_receive(y,f);
            [perfect,soft]=cdma_detect(y,f,tau);
            assert(isequal(hat,tau) && isequal(estimated,b) && isequal(perfect,b));
            if f.K==1, assert(isequal(soft,2*b-1)); end
            for k=1:f.K
                w=f.A+f.G+hat(k)+(1:f.Q);
                assert(isequal(shifted(k,w),tx(k,f.A+f.G+1:end)));
                assert(nnz(abs(sc(k,:))==max(abs(sc(k,:))))==1);
                checks=[checks;stage P f.K ids(k) tau(k) hat(k) w(1) w(end) ...
                    f.N nnz(estimated(k,:)~=b(k,:)) nnz(perfect(k,:)~=b(k,:))]; %#ok<AGROW>
            end
            fprintf('P=%d K=%d tau=%s estimated=%s errors=%d/%d, clean interval=%d chips\n',...
                P,f.K,mat2str(tau),mat2str(hat),nnz(estimated~=b),numel(b),numel(gap));
        end
    end
    fprintf('TEST %d completed with zero errors.\n',stage);
end
D.clean=array2table(checks,'VariableNames',{'Stage','PilotSymbols','Users','User','TrueLag',...
    'EstimatedLag','DataFirst','DataLast','Bits','EstimatedErrors','KnownErrors'});
writetable(D.clean,fullfile(out,'clean_checks.csv'));
end

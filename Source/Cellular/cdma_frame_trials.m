function [T,F] = cdma_frame_trials(C,W,p,budget,out)
%CDMA_FRAME_TRIALS Tests 4-6 after cdma_check_clean. Fixed user delays.
fprintf('\nTEST 4   Full frames in real AWGN, seed %d, %d frames per point\n',p.seedTiming,p.frames);
assert(isequal(p.testDB,[-10 -5 0 5]));
[F.trials,F.example]=sweep(C,W,p,p.testDB);
F.parameters=p;
F.noise=noiseSummary(F.trials);
disp(F.noise);
fprintf('TEST 4 completed. Every data symbol had energy L before combination.\n');
fprintf('\nTEST 5   Acquisition errors in chips\n');
F.acquisition=acquisition(F.trials,p);
disp(F.acquisition);
fprintf('TEST 5 completed. User counts and joint success agree with raw decisions.\n');
fprintf('\nTEST 6   Both receivers process exactly the same r\n');
F.ber=errorRates(F.trials,p);
disp(F.ber);
assert(isequal(F.ber.AllCorrectFrames,F.acquisition.AllCorrectFrames));
fprintf('TEST 6 completed. Matched decisions verified whenever the relevant delay was correct.\n');
F.status=table((1:6).',["Frame construction";"One clean user";"Three clean users";...
    "Real AWGN";"Timing statistics";"Paired BER"],repmat("Completed",6,1),...
    'VariableNames',{'Stage','Test','Status'});
writeResults(out,F);
T=table();
if isempty(budget), return; end
% Replay the original distance experiments. A separate stream reset maintains
% the old experiment's exact sequence of bits and Gaussian samples.
fprintf('\nRegression sweep over both carriers and seven distances\n');
raw=sweep(C,W,p,budget.EbN0dB);
T=repmat(budget,numel(p.pilots),1);
T.PilotSymbols=repelem(p.pilots(:),height(budget));
T.Frames=repmat(p.frames,height(T),1);
T.Bits=T.Frames*size(C,1)*p.bits;
T.SuccessFrames=zeros(height(T),1); T.KnownErrors=T.SuccessFrames;
T.EstimatedErrors=T.SuccessFrames;
for j=1:height(T)
    point=mod(j-1,height(budget))+1;
    ix=raw.PilotSymbols==T.PilotSymbols(j) & raw.Point==point;
    assert(all(raw.EbN0dB(ix)==T.EbN0dB(j)) && nnz(ix)==p.frames*size(C,1));
    T.SuccessFrames(j)=nnz(raw.AllCorrect(ix & raw.User==1));
    T.KnownErrors(j)=sum(raw.KnownErrors(ix));
    T.EstimatedErrors(j)=sum(raw.EstimatedErrors(ix));
end
T.AllUserSuccess=T.SuccessFrames./T.Frames;
T.KnownBER=T.KnownErrors./T.Bits;
T.EstimatedBER=T.EstimatedErrors./T.Bits;
T.TimingPenalty=T.EstimatedBER-T.KnownBER;
L=size(C,2);
T.PayloadFraction=p.bits*L./((T.PilotSymbols+p.bits)*L+p.guard);
ok=T.SuccessFrames==T.Frames;
assert(all(T.KnownErrors(ok)==T.EstimatedErrors(ok)));
writetable(raw,fullfile(out,'distance_trials.csv'));
end

function [D,e] = sweep(C,W,p,db)
% One noise vector per frame. Preserve the original stream order to make
% the distance experiment exactly reproducible against the archived run.
s=RandStream('mt19937ar','Seed',p.seedTiming);
K=size(C,1); db=db(:);
names={'PilotSymbols','Point','EbN0dB','Frame','User','TrueLag','EstimatedLag',...
    'ErrorChips','Correct','AllCorrect','Bits','KnownErrors','EstimatedErrors',...
    'NoiseVariance','NoiseMeanSquare','Seed'};
rows=zeros(K*numel(db)*numel(p.pilots)*p.frames,numel(names)); cursor=0;
e=[]; exampleFound=false;
for P=p.pilots
    f=cdma_format(C,W,P,p.bits,p.guard,p.lags);
    assert(all(ismember(p.delays,f.grid)) && all(f.Eb==f.L));
    noiseVar=f.Eb(1)./(2*10.^(db/10));
    prefix=f.A+max(f.grid);
    firstSamples=randn(s,prefix,p.frames);
    for frame=1:p.frames
        [tx,b]=cdma_transmit(f,s);
        power=reshape(tx(:,f.A+f.G+1:end),K,f.L,f.N).^2;
        assert(all(sum(power,2)==f.L,'all'),'Payload energy mismatch.');
        y=cdma_channel(tx,p.delays,f.capture);
        % Concatenation only specifies RNG draw order. Add the resulting
        % noise once to the entire received waveform, including the guard.
        unit=[firstSamples(:,frame).' randn(s,1,f.capture-prefix)];
        ms=mean(unit.^2);
        for i=1:numel(db)
            r=addNoise(y,unit,noiseVar(i));
            [hat,estimated,correlation]=cdma_receive(r,f);
            perfect=cdma_detect(r,f,p.delays);
            valid=hat==p.delays;
            assert(isequal(estimated(valid,:),perfect(valid,:)));
            ke=bitErrors(perfect,b); ee=bitErrors(estimated,b);
            for k=1:K
                cursor=cursor+1;
                rows(cursor,:)=[P i db(i) frame k p.delays(k) hat(k) hat(k)-p.delays(k) ...
                    valid(k) all(valid) f.N ke(k) ee(k) noiseVar(i) ms*noiseVar(i) p.seedTiming];
            end
            if nargout>1 && i==1 && P==p.pilots(1) && ~exampleFound && (frame==1 || ~all(valid))
                % First error at the lowest SNR, or the first trial if none.
                exampleFound=~all(valid);
                e=struct('format',f,'frame',frame,'db',db(i),'tx',tx,'bits',b,'clean',y,...
                    'received',r,'trueLag',p.delays,'hat',hat,'scores',correlation,...
                    'estimated',estimated,'perfect',perfect,'variance',noiseVar(i));
            end
        end
    end
    fprintf('P=%d | %d trials on each of %d points | %d received chips\n',P,p.frames,numel(db),f.capture);
end
assert(cursor==size(rows,1));
D=array2table(rows,'VariableNames',names);
end

function r=addNoise(y,unit,variance)
assert(isequal(size(y),size(unit)) && isreal(unit) && isfinite(variance) && variance>0);
r=y+sqrt(variance)*unit;
end

function e=bitErrors(a,b)
assert(isequal(size(a),size(b)));
e=sum(a~=b,2);
end

function T=noiseSummary(D)
keys=unique([D.PilotSymbols D.EbN0dB],'rows');
v=zeros(size(keys,1),6);
for j=1:size(keys,1)
    ix=D.User==1 & D.PilotSymbols==keys(j,1) & D.EbN0dB==keys(j,2);
    vv=unique(D.NoiseVariance(ix)); mm=mean(D.NoiseMeanSquare(ix));
    assert(isscalar(vv) && abs(mm/vv-1)<0.03,'Noise power check failed.');
    v(j,:)=[keys(j,:) nnz(ix) vv sqrt(vv) mm];
end
T=array2table(v,'VariableNames',{'PilotSymbols','EbN0dB','Frames','Variance','StdDev','MeasuredMeanSquare'});
end

function A=acquisition(D,p)
keys=unique([D.PilotSymbols D.EbN0dB],'rows');
v=zeros(size(keys,1),16);
for j=1:size(keys,1)
    ix=D.PilotSymbols==keys(j,1) & D.EbN0dB==keys(j,2);
    er=reshape(D.ErrorChips(ix),3,[]).';
    assert(size(er,1)==p.frames && all(ismember(D.EstimatedLag(ix),p.lags)));
    assert(isequal(er,reshape(D.EstimatedLag(ix)-D.TrueLag(ix),3,[]).'));
    ok=er==0; joint=all(ok,2);
    assert(isequal(joint,logical(D.AllCorrect(ix & D.User==1))));
    v(j,:)=[keys(j,:) p.frames sum(joint) mean(joint) mean(ok,1) mean(er,1) ...
        sqrt(mean(er.^2,1)) mean(er(:)) sqrt(mean(er(:).^2))];
end
A=array2table(v,'VariableNames',{'PilotSymbols','EbN0dB','Frames','AllCorrectFrames','AllSuccess',...
    'User1','User2','User3','Bias1','Bias2','Bias3','RMSE1','RMSE2','RMSE3','BiasAll','RMSEAll'});
end

function B=errorRates(D,p)
keys=unique([D.PilotSymbols D.EbN0dB],'rows');
v=zeros(size(keys,1),15);
for j=1:size(keys,1)
    ix=D.PilotSymbols==keys(j,1) & D.EbN0dB==keys(j,2);
    joint=ix & D.AllCorrect==1; individual=ix & D.Correct==1;
    n=sum(D.Bits(ix)); known=sum(D.KnownErrors(ix)); est=sum(D.EstimatedErrors(ix));
    assert(n==3*p.bits*p.frames && all(D.KnownErrors(individual)==D.EstimatedErrors(individual)));
    denom=sum(D.Bits(joint)); err=sum(D.EstimatedErrors(joint));
    nUser=sum(D.Bits(individual)); errUser=sum(D.EstimatedErrors(individual));
    v(j,:)=[keys(j,:) n known est known/n est/n (est-known)/n nnz(joint)/3 ...
        denom err ratio(err,denom) nUser errUser ratio(errUser,nUser)];
end
B=array2table(v,'VariableNames',{'PilotSymbols','EbN0dB','Bits','KnownErrors','EstimatedErrors',...
    'KnownBER','EstimatedBER','TimingPenalty','AllCorrectFrames','JointBits','JointErrors',...
    'ConditionalBER','UserCorrectBits','UserCorrectErrors','UserConditionalBER'});
end

function r=ratio(a,b)
r=NaN;
if b>0, r=a/b; end
end

function writeResults(out,F)
fields={'noise','acquisition','ber','trials','status'};
for j=1:numel(fields)
    writetable(F.(fields{j}),fullfile(out,[fields{j} '.csv']));
end
save(fullfile(out,'Full_Frames.mat'),'F','-v7');
end

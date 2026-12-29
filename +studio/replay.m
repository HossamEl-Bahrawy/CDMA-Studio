function e=replay(F,P,frame,db)
% Replay the exact mt19937ar draws in cdma_frame_trials/sweep.
p=F.parameters; v=F.example.format;
validateattributes(frame,{'double'},{'integer','scalar','>=',1,'<=',p.frames})
assert(ismember(P,p.pilots)&&ismember(db,p.testDB))
s=RandStream('mt19937ar','Seed',p.seedTiming);
for pilot=p.pilots
    f=cdma_format(v.code,v.symbols(:,1:4),pilot,p.bits,p.guard,p.lags);
    prefix=f.A+max(f.grid); first=randn(s,prefix,p.frames);
    for n=1:p.frames
        if pilot==P && n==frame
            [tx,b]=cdma_transmit(f,s);
            unit=[first(:,n).' randn(s,1,f.capture-prefix)];
            y=cdma_channel(tx,p.delays,f.capture);
            variance=f.L/(2*10^(db/10)); r=y+sqrt(variance)*unit;
            [hat,estimated,scores]=cdma_receive(r,f);
            perfect=cdma_detect(r,f,p.delays);
            D=F.trials; rows=D(D.Frame==frame & D.PilotSymbols==P & D.EbN0dB==db,:);
            assert(isequal(hat,rows.EstimatedLag.')&&isequal(rows.EstimatedErrors,sum(b~=estimated,2))&&...
                isequal(rows.KnownErrors,sum(b~=perfect,2)),'Replay does not match saved trials.');
            e=struct('format',f,'frame',frame,'db',db,'tx',tx,'bits',b,'clean',y,...
                'received',r,'trueLag',p.delays,'hat',hat,'scores',scores,...
                'estimated',estimated,'perfect',perfect,'variance',variance,'rows',rows);
            return
        end
        randi(s,[0 1],f.K,f.N);
        randn(s,1,f.capture-prefix);
    end
end
end
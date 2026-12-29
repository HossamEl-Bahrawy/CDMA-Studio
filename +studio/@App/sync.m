function sync(a,p)
t=a.theme;[side,canvas,plots]=a.panes(p,2,true);
list=["Pilot search","Frame structure","Frame statistics","Decoded data","Hybrid pilots","M-sequence offsets","Gold timing","Walsh timing","Hybrid search","Clean timing"];
keys=[repmat("Full_Frames.mat",1,4),"Phase7_Stage4_PilotLength_Results.mat","MSequence_Residual_Timing_Study.mat",...
    "Gold_Async_Timing_Output.mat","Synchronization_Analysis_Results.mat","Phase7_Stage1_Acquisition.mat","clean_checks.csv"];
list=[list(ismember(keys,a.data.names)) "Live pilot trial"];
if isempty(list),error('No timing studies saved in this run. Choose frames or a complete baseband run.');end
view=a.option('sync',list(1));a.field(side,'Study','sync',list,view,@(v)a.choose('sync',v));
colors={t.cyan,t.purple,t.amber,t.green};
if ismember(view,["Pilot search","Frame structure","Frame statistics","Decoded data"])
    z=studio.read(a.data,'Full_Frames');F=z.F;par=F.parameters;
    P=a.option('P',128);a.field(side,'Pilot symbols','P',string(par.pilots),P,@(v)a.choose('P',str2double(v)));
    if view~="Frame statistics"
        db=a.option('energy',-10);a.field(side,'Eb/N0 (dB)','energy',string(par.testDB),db,@(v)a.choose('energy',str2double(v)));
        frame=a.option('frame',F.example.frame);
        if par.frames>1,a.field(side,'Frame','frame',[1 par.frames],frame,@(v)a.choose('frame',v));end
        a.field(side,'User','user',string(1:3),a.user,@(v)a.change('user',str2double(v)));
        e=studio.replay(F,P,frame,db);u=a.user;f=e.format;T=e.rows;
        a.handles.caption.Text=sprintf('Trial %d of %d   /   User %d   /   Actual %d chips   /   Estimated %d   /   Error %+d   /   %d payload errors',...
            frame,par.frames,u,e.trueLag(u),e.hat(u),T.ErrorChips(u),T.EstimatedErrors(u));
        a.hint(side,sprintf('Replayed from seed %d. Lags and error counts checked against saved trials.',par.seedTiming),94);
        a.source=a.data.id+"   /   P"+P+"   /   "+db+" dB   /   frame "+frame+"   /   user "+u;
    end
end
switch view
    case "Live pilot trial"
        P=a.option('trialP',128);G=a.option('guard',24);tau=a.option('delay',7);
        db=a.option('trialDB',-10);seed=a.option('trialSeed',12806);
        a.field(side,'Pilot symbols','trialP',string([4 8 16 32 64 128 256]),P,@(v)a.choose('trialP',str2double(v)));
        a.field(side,'Guard chips','guard',[24 128],G,@(v)a.choose('guard',v));
        a.field(side,'User 2 delay (chips)','delay',[0 24],tau,@(v)a.choose('delay',v));
        a.field(side,'Eb/N0 (dB)','trialDB',[-30 40],db,@(v)a.choose('trialDB',v));
        a.field(side,'Seed','trialSeed',[0 2^32-1],seed,@(v)a.choose('trialSeed',v));
        e=studio.trial(P,G,[0 tau 15],db,seed,1000);
        a.source="Live H3   /   P"+P+"   /   guard "+G+"   /   lag "+tau+"   /   "+db+" dB   /   seed "+seed;
        a.handles.provenance.Text='LIVE LAB   /   Pilot trial';a.handles.provenance.Tooltip=char(a.source);
        a.handles.caption.Text=sprintf('Hybrid H3   /   1,000 bits per user   /   %d of 3 acquired   /   %d payload errors',nnz(e.hat==e.trueLag),nnz(e.estimated~=e.bits));
        a.plotView(plots,e.format.grid,abs(e.scores),["U1","U2","U3"],colors,'Pilot search','Lag (chips)','Absolute correlation');
        a.plotView(plots,1:1000,cumsum(e.estimated~=e.bits,2),["U1","U2","U3"],colors,'Error accumulation','Bit','Errors');
        T=table((1:3)',e.trueLag',e.hat',e.hat'-e.trueLag',sum(e.perfect~=e.bits,2),sum(e.estimated~=e.bits,2),...
            'VariableNames',{'User','Actual','Estimate','Residual','KnownErrors','AcquiredErrors'});
        a.hint(side,'One independent frame. Users 1 and 3 remain at 0 and 15 chips.',75);
    case "Pilot search"
        scores=abs(e.scores(u,:));
        ax=a.plotView(plots,f.grid,scores,"Score",{t.cyan},'Matched filter','Lag (chips)','Absolute correlation');
        hold(ax,'on'); plot(ax,e.hat(u),max(scores),'o','MarkerFaceColor',t.amber,'MarkerSize',8,'Color',t.amber);
        a.plotView(plots,1:32,f.symbols(u,1:32),"Pilot",{t.green},'Pilot prefix','Pilot symbol','Sign',"steps");
    case "Frame structure"
        ax=a.axesBox(plots);hold(ax,'on');
        n=min(3,par.frames);whichFrames=min(max(1,frame-1),par.frames-n+1)+(0:n-1);
        edges=[0 f.A f.A+f.G f.F];names=["Pilot","Guard","Payload"];
        for k=1:n
            for j=1:3
                x0=edges(j);x1=edges(j+1);
                patch(ax,[x0 x1 x1 x0],k+[-.27 -.27 .27 .27],[0 0 0],'FaceColor',colors{j},'EdgeColor','none','DisplayName',names(j));
            end
            xline(ax,f.A+f.G/2,'Color',t.purple,'LineWidth',2,'HandleVisibility','off');
        end
        ax.YTick=1:n;ax.YTickLabel=string(whichFrames);ylim(ax,[.45 n+.55]);xlim(ax,[0 f.F]);
        a.styleAxes(ax,'Independent captures','Frame chip','Trial',false);
        jj=f.A+(-18:54);
        a.plotView(plots,jj,e.tx(u,jj),"Chips",{t.cyan},'Silent guard · expanded','Transmit chip','Amplitude',"steps");
        a.hint(side,sprintf('Cyan pilot %d chips\nPurple guard %d chips\nAmber payload %d chips\nCapture %d chips',f.A,f.G,f.Q,f.capture),105);
        R=F.trials;T=R(R.PilotSymbols==P&R.EbN0dB==db&ismember(R.Frame,whichFrames)&R.User==u,:);
        T.FirstData=f.A+f.G+1+T.TrueLag; T.EstimatedFirst=f.A+f.G+1+T.EstimatedLag;
    case "Decoded data"
        ii=1:a.width;
        a.plotView(plots,ii,[e.bits(u,ii);e.estimated(u,ii)],["Actual","Acquired"],{t.cyan,t.green},'Frame payload','Bit','Value',"steps");
        a.plotView(plots,1:f.N,cumsum([e.perfect(u,:)~=e.bits(u,:);e.estimated(u,:)~=e.bits(u,:)],2),["Known","Estimated"],{t.cyan,t.purple},'Cumulative errors','Bit','Errors');
        T=table((1:f.N)',e.bits(u,:)',e.perfect(u,:)',e.estimated(u,:)','VariableNames',{'Bit','Input','Known','Acquired'});
    case "Frame statistics"
        A=F.acquisition;T=A(A.PilotSymbols==P,:);B=F.ber;B=B(B.PilotSymbols==P,:);
        a.handles.caption.Text=sprintf('%d trials per point   /   pilot %d   /   common received signal for both receivers',par.frames,P);
        a.plotView(plots,T.EbN0dB',[T.AllSuccess T.User1 T.User2 T.User3]',["All","U1","U2","U3"],colors,'Acquisition','Eb/N0 (dB)','Success rate');
        a.plotView(plots,T.EbN0dB',T.RMSEAll',"RMSE",{t.purple},'Residual error','Eb/N0 (dB)','RMSE (chips)');
        T=[T B(:,{'KnownBER','EstimatedBER'})];
    case "Hybrid pilots"
        z=studio.read(a.data,'Phase7_Stage4_PilotLength_Results');
        labels="P"+z.pilotLengths;
        a.handles.caption.Text=sprintf('Hybrid H3   /   %d trials   /   true offsets 0, 7 and 15 chips',z.numTrials);
        a.plotView(plots,z.EbN0dB,z.allUserSuccess,labels,colors,'All three acquired','Eb/N0 (dB)','Success rate');
        a.plotView(plots,z.EbN0dB,mean(z.userRMSE,3),labels,colors,'Mean user RMSE','Eb/N0 (dB)','Chips');
        T=array2table([z.EbN0dB' z.allUserSuccess' mean(z.userRMSE,3)'],'VariableNames',["EbN0dB" labels "RMSE"+labels]);
    case "Hybrid search"
        z=studio.read(a.data,'Phase7_Stage1_Acquisition');
        a.handles.caption.Text='H3   /   clean pilot search   /   128 symbols';
        a.plotView(plots,z.searchDelays,z.correlationCurves,["U1","U2","U3"],colors,'Pilot scores','Lag (chips)','Metric');
        a.plotView(plots,1:32,z.pilotSymbols(:,1:32),["U1","U2","U3"],colors,'Pilot symbols','Symbol','Value',"steps");
        T=table(z.actualDelays',z.estimatedDelays',z.delayErrors','VariableNames',{'Actual','Estimate','Error'});
    case "M-sequence offsets"
        z=studio.read(a.data,'MSequence_Residual_Timing_Study');x=z.residualErrors;
        a.handles.caption.Text='M-sequence   /   known offsets with a common residual timing error';
        a.plotView(plots,x,z.ber,z.SNRdB+" dB",colors,'Residual timing','Residual (chips)','BER',"ber");
        a.plotView(plots,x,z.bitErrors,z.SNRdB+" dB",colors,'Decision errors','Residual (chips)','Bits');
        T=array2table([x' z.ber' z.bitErrors'],'VariableNames',["Residual","BER"+(1:3),"Errors"+(1:3)]);
    case "Gold timing"
        z=studio.read(a.data,'Gold_Async_Timing_Output');
        a.handles.caption.Text='Gold 31   /   aligned vs offsets [0, 7, 15]   /   known timing';
        a.plotView(plots,z.EbN0dB,z.BER_overall,["Aligned","Delayed"],{t.purple,t.amber},'Asynchrony','Eb/N0 (dB)','BER',"ber");
        a.plotView(plots,1:3,z.decisionMarginNoiseless',["Aligned","Delayed"],{t.purple,t.amber},'Noiseless margins','User','Signed minimum');
        T=array2table([z.EbN0dB' z.BER_overall'],'VariableNames',{'EbN0dB','AlignedBER','DelayedBER'});
    case "Walsh timing"
        z=studio.read(a.data,'Synchronization_Analysis_Results');z=z.results.chipTiming;
        a.handles.caption.Text='Walsh SF 8   /   chip misalignment';
        a.plotView(plots,z.offsets,z.berPerUser,["U1","U2","U3"],colors,'Per-user BER','Offset (chips)','BER');
        a.plotView(plots,z.offsets,z.overallBER,"Overall",{t.amber},'Aggregate BER','Offset (chips)','BER');
        T=array2table([z.offsets' z.berPerUser' z.overallBER'],'VariableNames',{'Offset','User1','User2','User3','Overall'});
    case "Clean timing"
        T=studio.read(a.data,'clean_checks.csv');a.handles.caption.Text='Noise-free timing verification';
        a.plotView(plots,1:height(T),[T.TrueLag T.EstimatedLag]',["Actual","Acquired"],colors,'Delay estimates','Test','Chips');
        a.plotView(plots,1:height(T),(T.EstimatedLag-T.TrueLag)',"Error",{t.green},'Residual error','Test','Chips');
end
a.tableView(canvas,T);
end
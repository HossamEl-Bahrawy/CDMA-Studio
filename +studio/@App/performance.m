function performance(a,p)
t=a.theme; [side,canvas,g]=a.panes(p,1,true);
labels=["Aligned comparison","Walsh · energy","Walsh · SNR","Walsh · users","Walsh · spreading",...
    "M-sequence · payload","M-sequence · users","M-sequence · pilots","Gold · energy","Gold · timing","Gold · pilots",...
    "Hybrid · timing","Hybrid · load","Cellular · BER","Cellular · distance","Passband · Walsh","Passband · hybrid","Clean checks"];
files=["Phase5_Comparison_Results","Performance_Analysis_Results","Performance_Analysis_Results","MultiUser_Validation_Results","SF_Analysis_Results",...
    "MSequence_Pilot32_EndToEnd_Output","MSequence_User_Count_Study","MSequence_Pilot_Length_Statistical_Validation","Gold_Equal_EbN0_Comparison_Output",...
    "Gold_Stage12_EndToEnd_Output","Gold_Pilot_Length_Statistical_Validation","Phase7_Stage5_EndToEnd_Results","Hybrid_Phase4_Complete_Results",...
    "Full_Frames","CDMA_Bands","walsh_AWGN","hybrid_AWGN","clean_checks"];
files=files+".mat";files(end-2:end)=replace(files(end-2:end),".mat",".csv");
valid=ismember(files,a.data.names);choices=labels(valid);
if isempty(choices),error('No performance records in this run.');end
v=a.option('study',choices(1));idx=find(labels==v);
a.field(side,'Experiment','study',choices,v,@(x)a.choose('study',x));
z=studio.read(a.data,files(idx));colors={t.cyan,t.purple,t.amber,t.green};unit='Eb/N0 (dB)'; yunit='BER';kind="ber";
extra=table();hint="Log scale omits measured zeros. The table retains exact values.";
switch idx
    case 1
        x=z.EbN0dB;Y=squeeze(z.ber(3,:,:));names=["Walsh4","Gold31","Hybrid124"];colors={t.amber,t.purple,t.cyan};
        note="Phase 5   /   equal Eb/N0, aligned users, common bits   /   Gold length 31";
        extra=array2table(squeeze(z.errors(3,:,:))','VariableNames',{'WalshErrors','GoldErrors','HybridErrors'});
    case {2,3}
        x=z.EbN0_dB;if idx==3,x=z.SNR_values;unit='Composite SNR (dB)';end
        Y=[z.BER_overall;z.BER_theory;z.BER_per_user];names=["Overall","Theory","User1","User2","User3"];
        colors={t.amber,t.fg,t.purple,t.cyan,t.green}; note="Walsh SF 8   /   100,000 bits per user   /   coherent BPSK";
        extra=table(z.totalBitErrors','VariableNames',{'BitErrors'});
    case {4,5}
        w=z.results;x=w.SNR_values;unit='Composite SNR (dB)';Y=w.overallBER;
        if idx==4,names="K"+w.K_values;else,names="SF"+w.SF_values;end
        note="Walsh   /   composite SNR held fixed across configurations";
    case 6
        x=z.SNRdB;unit='SNR (dB)';Y=z.payloadBER;names="Payload";colors={t.green};note="M-sequence   /   pilot 32   /   acquired delays";
        extra=table(z.totalBitErrors',z.totalBits',z.acqSuccess',z.timingRMSE','VariableNames',{'Errors','Bits','Success','RMSE'});
    case 7
        x=z.SNRdB;unit='SNR (dB)';Y=z.ber;names="K"+z.activeUsers;note="M-sequence   /   changing active user count";
    case {8,11}
        if idx==8,x=z.SNRdB;unit='SNR (dB)';Y=z.acqProbability;else,x=z.EbN0dB;Y=z.successAll;end
        names="Pilot"+z.pilotLengths;kind="line";yunit='All-user acquisition rate';if idx==8,trials=z.numTrials;else,trials=z.Ntrials;end
        note=trials+" trials per point   /   joint success";
        hint="Pilot lengths are measured in symbols.";
    case 9
        x=z.EbN0dB;Y=z.BER_overall;names=["SF7","SF15exploratory","SF31"];
        note="Gold   /   equal Eb/N0   /   length 15 failed the preferred-pair check";
    case 10
        x=z.EbN0dB;Y=[z.berPerfectOverall;z.berAcquiredOverall];names=["Perfect","Acquired"];
        note="Gold 31   /   pilot 128   /   same noisy frame";
        extra=table(sum(z.errorsAcquired,1)',sum(z.bitsAcquired,1)',z.acqSuccessAll','VariableNames',{'Errors','Bits','Success'});
    case {12,14,17}
        P=a.option('perfP',128);a.field(side,'Pilot symbols','perfP',["128","256"],P,@(s)a.choose('perfP',str2double(s)));
        if idx==12
            k=find(z.pilotLengths==P);x=z.EbN0dB;Y=[mean(z.perfectBER(k,:,:),3);mean(z.estimatedBER(k,:,:),3)];
            extra=table(sum(z.estimatedErrorCount(k,:,:),3)',z.allUserAcqSuccess(k,:)','VariableNames',{'Errors','Success'});
        else
            if idx==14,z=z.F.ber;end
            z=z(z.PilotSymbols==P,:);x=z.EbN0dB';Y=[z.KnownBER z.EstimatedBER]';extra=z(:,{'KnownErrors','EstimatedErrors'});
        end
        names=["Known","Estimated"];note="Hybrid H3   /   matched timing comparison   /   pilot "+P;
    case 13
        x=1:3;Y=z.loadBER([1 3 6],:);names=["H1","H3","H6"];unit='Active users';
        note="Hybrid   /   "+z.loadEbN0dB+" dB Eb/N0   /   changing load";
    case 15
        z=z.R.timing;z=z(z.PilotSymbols==128,:);x=z.DistanceM(1:7)';Y=reshape(z.EstimatedBER,7,[])';
        names=["B3","n78"];unit='Distance (m)';note="H3   /   pilot 128   /   estimated timing";
    case 16
        x=z.EbN0dB';Y=[z.BER z.theory]';names=["Walsh","Theory"];colors={t.amber,t.fg};
        extra=z(:,{'errors','SNRdB'});note="Coherent passband   /   composite chip SNR converted to Eb/N0";
    case 18
        x=1:height(z);Y=z.EstimatedErrors';names="Errors";kind="line";unit='Check';yunit='Errors';note="Noiseless receiver checks";
        extra=z(:,{'PilotSymbols','User','Bits'});hint="Only clean checks are available in this study.";
end
a.handles.caption.Text=note;
a.plotView(g,x,Y,names,colors,v,unit,yunit,kind);
T=array2table([x(:) Y'],'VariableNames',[string(matlab.lang.makeValidName(unit)) reshape(names,1,[])]);
if width(extra),T=[T extra];end
a.tableView(canvas,T);
if kind=="ber",a.field(side,'BER scale','scale',["Log","Linear"],a.prefs.scale,@(s)scale(s));end
a.hint(side,hint,72);
a.hint(side,'Run the aligned lab for a four-family comparison at equal Eb/N0 with identical data.',98);
side.RowHeight=[side.RowHeight {35}];a.button(side,'Compare four families',@compare,'compare',true);
    function scale(s)
        a.pref('scale',s);a.redraw()
    end
    function compare()
        a.options.signal3="Compare aligned links";a.show(3)
    end
end
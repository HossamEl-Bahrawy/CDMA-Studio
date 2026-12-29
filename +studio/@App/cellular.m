function cellular(a,p)
t=a.theme; [side,canvas,plots]=a.panes(p,2,true);
if any(a.data.names=="CDMA_Bands.mat")
    r=studio.read(a.data,'CDMA_Bands');r=r.R;
    list=["Link budget","Link experiment","RF and spectrum","Mobile BER","Distance and timing","Aligned control","Clean checks"];
    if any(a.data.names=="regression.csv"),list(end+1)="Regression";end
elseif any(a.data.names=="Clean_Checks.mat")
    r=studio.read(a.data,'Clean_Checks');r=r.R;list=["Clean checks","Link budget","Link experiment"];
elseif any(a.data.names=="Full_Frames.mat")
    delete(p.Children);a.sync(p);return
else
    error('Select a cellular, frames, clean, quick or full run for this view.')
end
view=a.option('bands',list(1));
a.field(side,'Measurement','bands',list,view,@(v)a.choose('bands',v));
q=r.settings;
if ismember(view,["Link budget","Link experiment","RF and spectrum","Mobile BER","Distance and timing"])
    band=a.option('band',q.band(1));b=find(q.band==band);
    a.field(side,'Band','band',q.band,band,@(v)a.choose('band',v));
    a.handles.caption.Text=sprintf('%s    /    %.2f MHz    /    %.0f bit/s per user    /    %.0f dBm EIRP    /    Noise figure %.0f dB',band,q.fcHz(b)/1e6,q.Rb,q.eirpDBm,q.noiseFigureDB);
end
if view=="RF and spectrum" || view=="Mobile BER"
    sf=a.option('sf',124);k=1+(sf==124);
    a.field(side,'Spreading factor','sf',["8","124"],sf,@(v)a.choose('sf',str2double(v)));
end
switch view
    case "RF and spectrum"
        T=r.rfCheck;w=r.rf(k,b);s=r.spectra(k);
        a.plotView(plots,w.timeNs,w.samples,"RF",{t.cyan},'Carrier transition','Time from boundary (ns)','Amplitude');
        a.plotView(plots,s.offsetHz',10*log10(s.basebandPSD'/max(s.basebandPSD)),"Spectrum",{t.purple},'Pulse spectrum','Offset from carrier (Hz)','dB from peak');
        a.hint(side,sprintf('RF integration %.1f GHz\nEnvelope span %.0f kHz',q.rfFs/1e9,2*s.Rc/1000),56);
    case "Link experiment"
        distance=a.option('metres',1000);power=a.option('power',0);rate=a.option('bitRate',1000);
        a.field(side,'Distance (m)','metres',string(q.distanceM),distance,@(v)a.choose('metres',str2double(v)));
        a.field(side,'EIRP per user (dBm)','power',[-10 10],power,@(v)a.choose('power',v));
        a.field(side,'Bit rate (bit/s)','bitRate',[500 2000],rate,@(v)a.choose('bitRate',v));
        row=r.linkBudget(r.linkBudget.Band==band & r.linkBudget.DistanceM==distance,:);
        rx=power-row.PathLossDB;
        db=rx-q.noiseDBmHz-10*log10(rate);
        z=studio.experiment(r.Hybrid,3,1000,q.seedData,"Eb/N0",db);
        a.source="Live AWGN   /   path loss from "+a.data.id+"   /   "+band+"   /   "+distance+" m   /   "+power+" dBm   /   "+rate+" bit/s";
        a.handles.provenance.Text="LIVE LAB   /   "+a.data.id;a.handles.provenance.Tooltip=char(a.source);
        a.handles.caption.Text=sprintf('%s   /   H3   /   %.0f kchip/s   /   %.2f dBm received   /   %.2f dB Eb/N0   /   BER %.4g',band,rate*124/1000,rx,db,z.ber);
        a.plotView(plots,1:64,[z.clean(1:64);z.rx(1:64)],["Clean","Received"],{t.cyan,t.purple},'Aligned channel','Chip','Amplitude');
        a.plotView(plots,1:1000,cumsum(z.bits~=z.hard,2),["U1","U2","U3"],{t.cyan,t.amber,t.purple},'Accumulated errors','Bit','Bit errors');
        T=table(distance,power,row.PathLossDB,rx,db,z.ber,'VariableNames',{'Metres','EIRPdBm','LossDB','RxDBm','EbN0dB','BER'});
        a.hint(side,'Live aligned AWGN trial using the selected link budget. No fading or timing acquisition.',98);
    case "Link budget"
        T=r.linkBudget(r.linkBudget.Band==band,:);
        a.plotView(plots,T.DistanceM',T.PathLossDB',"Loss",{t.amber},'Urban macro path loss','Distance (m)','Path loss (dB)');
        a.plotView(plots,T.DistanceM',T.RxPerUserDBm',"Power",{t.purple},'Per-user reception','Distance (m)','Power (dBm)');
    case "Mobile BER"
        T=r.mobile(r.mobile.Band==band&r.mobile.SF==sf,:);
        a.plotView(plots,T.DistanceM',[T.AWGNBER T.MultipathBER T.BPSKTheory]',["AWGN","Multipath","Theory"],{t.cyan,t.purple,t.fg},'Aligned users','Distance (m)','BER',"ber");
        a.plotView(plots,T.DistanceM',T.EbN0dB',"Energy",{t.green},'Received energy','Distance (m)','Eb/N0 (dB)');
    case "Distance and timing"
        pilot=a.option('dp',128);a.field(side,'Pilot symbols','dp',string(q.pilots),pilot,@(v)a.choose('dp',str2double(v)));
        T=r.timing(r.timing.Band==band&r.timing.PilotSymbols==pilot,:);
        a.plotView(plots,T.DistanceM',[T.EstimatedBER T.KnownBER]',["Estimated","Known"],{t.purple,t.cyan},'Timing penalty','Distance (m)','BER',"ber");
        a.plotView(plots,T.DistanceM',T.AllUserSuccess',"Joint",{t.green},'All delays correct','Distance (m)','Success rate');
    case "Aligned control"
        T=r.control;
        a.handles.caption.Text='Aligned 3-user AWGN control   /   equal Eb/N0   /   ideal synchronization';
        a.plotView(plots,T.EbN0dB',[T.WalshBER T.HybridBER T.BPSKTheory]',["Walsh","Hybrid","Theory"],{t.amber,t.cyan,t.fg},'Control links','Eb/N0 (dB)','BER',"ber");
        a.plotView(plots,T.EbN0dB',[T.WalshErrors T.HybridErrors]',["Walsh","Hybrid"],{t.amber,t.cyan},'Payload errors','Eb/N0 (dB)','Bits');
    case "Clean checks"
        T=r.checks.clean;
        a.handles.caption.Text='Noiseless tests 2 and 3   /   known and acquired delays   /   1,000 bits per user';
        a.plotView(plots,1:height(T),[T.TrueLag T.EstimatedLag]',["Actual","Estimated"],{t.green,t.purple},'Clean acquisition','Test row','Lag (chips)');
        a.plotView(plots,1:height(T),T.EstimatedErrors',"Errors",{t.green},'Recovered payload','Test row','Errors');
    case "Regression"
        T=studio.read(a.data,'regression.csv');
        a.handles.caption.Text=sprintf('%d / %d fields identical to OriginalBands. Strict comparison, including floating-point RF.',nnz(T.Identical),height(T));
        if ~all(T.Identical)
            a.handles.caption.FontColor=t.amber;
            a.hint(side,'Strict regression failed. Inspect regression.csv and Studio.json for the separate RF audit.',95);
        end
        a.plotView(plots,1:height(T),double(T.Identical'),"Exact",{t.amber},'Exact equality','Field index','1 = match');
        a.plotView(plots,1:height(T),T.Rows',"Rows",{t.cyan},'Compared records','Field index','Rows');
end
a.tableView(canvas,T);
a.hint(side,'Software CDMA experiments at LTE B3 and NR n78 frequencies. No connection to a cellular network.',100);
if any(a.data.names=="Full_Frames.mat")
    side.RowHeight=[side.RowHeight {34}];a.button(side,'Inspect frames',@()a.show(10),'inspectFrames');
end
end
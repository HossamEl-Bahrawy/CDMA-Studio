function engineering(a,p)
t=a.theme;names=a.data.names;
switch a.page
    case 8
        [side,canvas,plots]=a.panes(p,2,true);
        keys=["Walsh","Hybrid"];links=keys(ismember(lower(keys)+"_passband.mat",names));
        if isempty(links),error('No RF link records in this run. Select passband, quick or all.');end
        link=a.option('rf',links(1));
        a.field(side,'RF link','rf',links,link,@(v)a.choose('rf',v));
        r=studio.read(a.data,lower(link)+"_passband");
        pages=["RF waveform","Chip recovery","Power spectrum"];
        if ~isempty(r.noisy),pages(end+1)="AWGN performance";end
        view=a.option('radio',pages(1));if ~ismember(view,pages),view=pages(1);end
        a.field(side,'View','radio',pages,view,@(v)a.choose('radio',v));
        a.handles.caption.Text=sprintf('%s    /    %.0f kHz carrier    /    %.0f kchip/s    /    %.0f kHz null span    /    Fs %.0f kHz',link,r.carrierHz/1000,r.chipRate/1000,2*r.chipRate/1000,r.sampleRateHz/1000);
        a.hint(side,sprintf('%d bit/s per user\n%d samples per chip\n%d clean bit errors\nMax chip error %.3g',r.bitRate,r.samplesPerChip,sum(r.errorsPerUser),r.maxChipError),100);
        a.hint(side,'Ideal carrier lock. The clean received RF equals the transmitted waveform. Noisy trials save statistics only.',112);
        if view=="AWGN performance"
            T=r.noisy;
            if link=="Walsh"
                a.plotView(plots,T.SNRdB',[T.BER T.theory]',["Walsh","Theory"],{t.amber,t.fg},'RF decisions','Chip SNR (dB)','BER',"ber");
                a.plotView(plots,T.SNRdB',T.chipNoiseRatio',"Measured",{t.red},'Noise calibration','Chip SNR (dB)','Power / target');
            else
                a.plotView(plots,T.EbN0dB(1:4)',reshape(T.EstimatedBER,4,[])',["128","256"],{t.cyan,t.purple},'Estimated timing','Eb/N0 (dB)','BER',"ber");
                a.plotView(plots,T.EbN0dB(1:4)',reshape(T.AllUserSuccess,4,[])',["128","256"],{t.cyan,t.purple},'All users','Eb/N0 (dB)','Success rate');
            end
        elseif view=="Power spectrum"
            x=r.frequencyHz(:)/1e3;y=r.psd(:);
            keep=x<=4*r.chipRate/1000;
            a.plotView(plots,x',y',"PSD",{t.cyan},'Welch estimate','Frequency (kHz)','Power / Hz');
            a.plotView(plots,x(keep)',10*log10(y(keep)'/max(y)),"Relative",{t.purple},'Near carrier','Frequency (kHz)','dB from peak');
            T=table(x,y,'VariableNames',{'FrequencyKHz','PowerPerHz'});
        else
            a.field(side,'Chips in view','rfN',["4","8","16","32"],a.option('rfN',8),@(v)a.choose('rfN',str2double(v)));
            n=a.options.rfN; ii=1:n; samples=1:n*r.samplesPerChip;sec=(samples-1)/r.sampleRateHz;
            carrier=sqrt(2)*cos(2*pi*sec*r.carrierHz);rf=r.waveform(samples);
            if view=="RF waveform"
                a.plotView(plots,sec*1e6,carrier,"Carrier",{t.amber},'Local oscillator','Time (µs)','Amplitude');
                a.plotView(plots,sec*1e6,rf,"RF",{t.cyan},'Clean RF · TX and RX','Time (µs)','Amplitude');
                T=table((sec*1e6)',carrier',rf','VariableNames',{'TimeUs','Carrier','RF'});
            else
                a.plotView(plots,ii,r.txChips(ii),"TX",{t.cyan},'Composite baseband','Chip','Amplitude',"steps");
                a.plotView(plots,ii,r.rxChips(ii),"RX",{t.green},'Coherent output','Chip','Amplitude',"steps");
                T=table(ii',r.txChips(ii)',r.rxChips(ii)','VariableNames',{'Chip','Transmit','Recover'});
            end
        end
        a.tableView(canvas,T);
    case 9
        a.cellular(p)
    case 10
        a.sync(p)
    case 11
        a.performance(p)
end
end
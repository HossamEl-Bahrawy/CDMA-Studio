function s=chain(d,family,h)
% Load the actual saved symbol decisions. Flatten chips in transmission order.
switch string(family)
    case "Walsh"
        a=studio.read(d,'Member3_Transmitter_Output','C','data','bpskSymbols','chipStream','seed');
        y=studio.read(d,'Member4_Channel_Output','compositeSignal','receivedSignal');
        b=studio.read(d,'Noiseless_Receiver_Results','detectedBits','despreadSymbols');
        s.clean=reshape(y.compositeSignal.',1,[]); s.rx=reshape(y.receivedSignal.',1,[]);
        s.stream=a.chipStream; s.seed=a.seed;
    case "M-sequence"
        a=studio.read(d,'MSequence_Transmitter_Output','C','data','bpskSymbols','chipStream','seed');
        b=studio.read(d,'MSequence_Receiver_Noiseless_Output','detectedBits','softSymbols','compositeChipStream');
        b.despreadSymbols=b.softSymbols; s.clean=sum(a.chipStream,1); s.rx=b.compositeChipStream;
        s.stream=a.chipStream; s.seed=a.seed;
    case "Gold"
        a=studio.read(d,'Gold_Transmitter_Output','C','data','bpskSymbols','userChipStreams','compositeSignal','txInfo');
        b=studio.read(d,'Gold_Receiver_Noiseless_Output','detectedBits','despreadSymbols','Y');
        s.clean=a.compositeSignal; s.rx=reshape(b.Y.',1,[]); s.stream=a.userChipStreams; s.seed=a.txInfo.randomSeed;
    case "Hybrid"
        a=studio.read(d,"Hybrid_TX_H"+h);
        b=studio.read(d,"Hybrid_RX_H"+h);
        a.C=a.hybridCodes; s.stream=reshape(permute(a.spreadSignals,[1 3 2]),a.K,[]);
        s.clean=reshape(a.compositeSignal.',1,[]); s.rx=s.clean; s.seed=a.randomSeed;
    otherwise
        error('Unknown system.')
end
s.bits=a.data; s.bpsk=a.bpskSymbols; s.C=a.C; s.hard=b.detectedBits; s.soft=b.despreadSymbols;
assert(isequal(size(s.bits),size(s.soft),size(s.hard),size(s.bpsk))&&numel(s.rx)==size(s.stream,2));
end
function s=experiment(C,K,N,seed,kind,level)
% Aligned lab using isolated project routines. One chip stream per user.
validateattributes(K,{'double'},{'integer','scalar','>=',1,'<=',3});
validateattributes(N,{'double'},{'integer','scalar','>=',1,'<=',10000});
validateattributes(seed,{'double'},{'integer','scalar','>=',0,'<=',2^32-1});
validateattributes(level,{'double'},{'real','scalar','finite','>=',-30,'<=',40});
s.C=C(1:K,:); L=size(C,2);
[s.bits,s.bpsk]=generate_user_data(K,N,seed); s.seed=seed;
s.stream=cdma_spread(s.bpsk,s.C);
s.clean=cdma_channel(s.stream,zeros(1,K),N*L);
s.power=mean(s.clean.^2);
switch string(kind)
    case "Clean"
        s.rx=s.clean; s.variance=0;
    case "Eb/N0"
        s.variance=L/(2*10^(level/10));
        r=RandStream('mt19937ar','Seed',mod(seed+1,2^32));
        s.rx=s.clean+sqrt(s.variance)*randn(r,1,N*L);
    case "Chip SNR"
        state=rng; restore=onCleanup(@()rng(state)); rng(mod(seed+1,2^32),'twister');
        [s.rx,~,s.variance]=apply_awgn_channel(s.clean,level);
    otherwise
        error('Unsupported noise convention.')
end
s.noise=s.rx-s.clean; s.noisePower=mean(s.noise.^2);
s.soft=despread_cdma_signal_new(reshape(s.rx,L,[]).',s.C);
[~,s.hard]=detect_bpsk_symbols(s.soft);
s.errors=sum(s.bits~=s.hard,2);
s.ber=sum(s.errors)/numel(s.bits);
end
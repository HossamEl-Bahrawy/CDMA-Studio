function e=trial(P,G,tau,db,seed,N)
% One independent asynchronous H3 frame, following cdma_frame_trials.
validateattributes(P,{'double'},{'integer','scalar','>=',4,'<=',256});
validateattributes(G,{'double'},{'integer','scalar','>=',24,'<=',128});
validateattributes(tau,{'double'},{'integer','size',[1 3],'>=',0,'<=',24});
validateattributes(db,{'double'},{'finite','scalar','>=',-30,'<=',40});
validateattributes(seed,{'double'},{'integer','scalar','>=',0,'<=',2^32-1});
validateattributes(N,{'double'},{'integer','scalar','>=',1,'<=',10000});
C=studio.codes("Hybrid",3);[~,W]=generate_walsh_codes(4,3);
f=cdma_format(C,W,P,N,G,0:24);s=RandStream('mt19937ar','Seed',seed);
prefix=f.A+max(f.grid);first=randn(s,1,prefix);
[tx,b]=cdma_transmit(f,s);y=cdma_channel(tx,tau,f.capture);
variance=f.L/(2*10^(db/10));
r=y+sqrt(variance)*[first randn(s,1,f.capture-prefix)];
[hat,estimated,scores]=cdma_receive(r,f);
perfect=cdma_detect(r,f,tau);
e=struct('format',f,'tx',tx,'bits',b,'clean',y,'received',r,'trueLag',tau,...
    'hat',hat,'scores',scores,'estimated',estimated,'perfect',perfect,'variance',variance);
end
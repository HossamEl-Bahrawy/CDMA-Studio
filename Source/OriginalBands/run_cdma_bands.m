function R = run_cdma_bands(nFrames, showPlots)
%RUN_CDMA_BANDS Three-user CDMA on carriers in LTE B3 and NR n78.
%   R = run_cdma_bands;            % full run, 100 frames per condition
%   R = run_cdma_bands(5);         % short demonstration
%   R = run_cdma_bands(100,false); % save plots without opening windows
% Base MATLAB only. Simulation only. No radio, cellular stack or toolbox.
% The operating bands specify carrier frequencies. The signals are the
% project's Walsh SF 8 and Walsh-Gold H3 SF 124 direct-sequence signals.

if nargin<1, nFrames=100; end
if nargin<2, showPlots=true; end
validateattributes(nFrames,{'numeric'},{'scalar','integer','positive','finite'});
validateattributes(showPlots,{'logical','numeric'},{'scalar','binary'});
out=fullfile(fileparts(mfilename('fullpath')),'Band_Results');
if ~isfolder(out), mkdir(out); end

% Scenario. EIRP is the active power of ONE user, before spreading.
p.frames=double(nFrames);
p.bits=1000; p.Rb=1000; p.speedKmh=30; p.rmsDelay=300e-9;
p.eirpDBm=0; p.noiseFigureDB=5; p.temperatureK=290;
p.distanceM=(750:250:2250).'; p.controlDB=(-4:2:8).';
p.pilots=[128 256]; p.delays=[0 7 15]; p.guard=24; p.lags=0:24;
p.c=299792458; p.rfFs=24.8e9; p.nAngles=32;
p.seedData=12804; p.seedChannel=12805; p.seedTiming=12806;
p.band=["LTE B3";"NR n78"];
p.channel=[1575;633334]; % EARFCN (DL), NR-ARFCN (15/30 kHz raster)
p.fcHz=[1805e6+100e3*(p.channel(1)-1200); ...
        3000e6+15e3*(p.channel(2)-600000)];
p.edgesHz=[1805 1880;3300 3800]*1e6;
p.fdHz=(p.speedKmh/3.6)*p.fcHz/p.c;
p.noiseDBmHz=10*log10(1.380649e-23*p.temperatureK*1000)+p.noiseFigureDB;
assert(all(p.fcHz-124*p.Rb>p.edgesHz(:,1) & p.fcHz+124*p.Rb<p.edgesHz(:,2)));
assert(all(p.distanceM>=10 & p.distanceM<=5000));
assert(max(p.lags)<=p.guard && all(ismember(p.delays,p.lags)));
assert(p.rfFs>2*(max(p.fcHz)+124*p.Rb));
assert(all(mod(p.pilots,4)==0));
[C,W]=projectCodes();
[p.tapSeconds,p.tapPower]=tdlProfile(p.rmsDelay);
assert(max(p.tapSeconds)*124*p.Rb<1,'The two-chip overlap model requires delay < Tc.');
R.settings=p; R.Walsh=C{1}; R.Hybrid=C{2};
R.linkBudget=urbanBudget(p);
fprintf('Three users | %d frames | %d bits/user/frame | %g bit/s/user\n', ...
    p.frames,p.bits,p.Rb);
fprintf('Fixed carriers: %.3f MHz (B3) and %.3f MHz (n78)\n',p.fcHz/1e6);
disp(R.linkBudget(R.linkBudget.DistanceM==1000,:))

% Direct RF check at each carrier, using the report seeds and code order.
[R.rf,R.spectra,R.rfCheck]=directRadio(C,p);
disp(R.rfCheck)
% The two experiments below use different synchronization assumptions.
[R.control,R.mobile]=alignedLinks(C,p,R.linkBudget);
R.timing=pilotFrames(C{2},W,p,R.linkBudget);

names={'rfCheck','linkBudget','control','mobile','timing'};
for i=1:numel(names)
    writetable(R.(names{i}),fullfile(out,[names{i} '.csv']));
end
save(fullfile(out,'CDMA_Bands.mat'),'R','-v7');
drawResults(R,out,logical(showPlots));
fprintf('Results saved in %s\n',out);
end

function [C,W]=projectCodes()
% Sylvester ordering and bipolar signs match run_cdma_passband.m.
H2=[1 1;1 -1]; H=kron(H2,kron(H2,H2));
W=H(1:3,1:4); C={H(1:3,:), zeros(3,124)};
a=ones(1,31);
for n=1:26, a(n+5)=xor(a(n+2),a(n)); end
b=a(1+mod(3*(0:30),31)); shifts=[0 5 12];
for u=1:3
    g=1-2*double(xor(a,circshift(b,[0 shifts(u)])));
    C{2}(u,:)=kron(W(u,:),g);
end
for q=1:2
    L=size(C{q},2);
    assert(isequal(C{q}*C{q}.',L*eye(3)) && all(abs(C{q}(:))==1));
end
end

function T=urbanBudget(p)
% 3GPP TR 38.901, Table 7.4.1-1. Outdoor urban macro, median NLOS.
% Effective environment height 1 m at the chosen 1.5 m terminal height.
hBS=25; hUT=1.5; hE=1;
DistanceM=repmat(p.distanceM,2,1); n=numel(p.distanceM);
Band=repelem(p.band,n); CarrierMHz=repelem(p.fcHz/1e6,n);
MaxDopplerHz=repelem(p.fdHz,n); fGHz=CarrierMHz/1000;
bp=4*(hBS-hE)*(hUT-hE).*CarrierMHz*1e6/p.c;
d3=hypot(DistanceM,hBS-hUT);
los=28+22*log10(d3)+20*log10(fGHz);
far=DistanceM>bp;
los(far)=28+40*log10(d3(far))+20*log10(fGHz(far)) ...
    -9*log10(bp(far).^2+(hBS-hUT)^2);
nlos=13.54+39.08*log10(d3)+20*log10(fGHz)-0.6*(hUT-1.5);
PathLossDB=max(los,nlos);
RxPerUserDBm=p.eirpDBm-PathLossDB;
EbN0dB=RxPerUserDBm-p.noiseDBmHz-10*log10(p.Rb);
T=table(Band,CarrierMHz,DistanceM,PathLossDB,RxPerUserDBm,EbN0dB,MaxDopplerHz);
end

function [rf,S,T]=directRadio(C,p)
% One actual 1 ms, three-user RF symbol per code and band. Keep the
% oscillator phase continuous across chip boundaries. Divide the projection
% by the sampled oscillator energy, including fractional carrier cycles.
seeds=[1 20261209]; rows=zeros(4,8); k=0;
for q=1:2
    L=size(C{q},2); Rc=L*p.Rb; M=round(p.rfFs/Rc);
    assert(abs(M*Rc-p.rfFs)<1e-6);
    s=RandStream('mt19937ar','Seed',seeds(q));
    d=2*randi(s,[0 1],3,p.bits)-1;
    chips=reshape(C{q}.'*d,1,[]);
    S(q)=pulseSpectrum(chips,Rc); %#ok<AGROW>
    edge=find(chips(1:L-1).*chips(2:L)<0,1);
    assert(~isempty(edge));
    for b=1:2
        fc=p.fcHz(b); recovered=zeros(1,L);
        t=(0:M-1)/p.rfFs;
        for j=1:L
            phase=2*pi*mod((j-1)*fc/Rc,1);
            lo=sqrt(2)*cos(2*pi*fc*t+phase);
            passband=chips(j)*lo;
            recovered(j)=dot(passband,lo)/dot(lo,lo);
        end
        cleanErrors=nnz((C{q}*recovered.'/L>=0)~=(d(:,1)>0));
        maxErr=max(abs(recovered-chips(1:L)));
        assert(maxErr<1e-9 && cleanErrors==0,'Direct RF recovery failed.');
        % Dense display samples around the first sign reversal. The full
        % symbol above is integrated at p.rfFs without retaining GB of RF.
        dt=(-600:600)*5e-12;
        x=chips(edge+double(dt>=0));
        rf(q,b).timeNs=dt*1e9; %#ok<AGROW>
        rf(q,b).samples=sqrt(2)*x.*cos(2*pi*(fc*dt+mod(edge*fc/Rc,1))); %#ok<AGROW>
        rf(q,b).txChips=chips(1:L); rf(q,b).rxChips=recovered; %#ok<AGROW>
        rf(q,b).boundary=edge; %#ok<AGROW>
        k=k+1;
        rows(k,:)=[fc/1e6,L,Rc,(fc-Rc)/1e6,(fc+Rc)/1e6,2*Rc/1e3,maxErr,cleanErrors];
    end
end
T=array2table(rows,'VariableNames',{'CarrierMHz','SF','ChipsPerSec','NullLowMHz', ...
    'NullHighMHz','SpanKHz','MaxChipError','BitErrorsInFirstSymbol'});
T=addvars(T,repmat(p.band,2,1),'Before',1,'NewVariableNames','Band');
end

function s=pulseSpectrum(chips,Rc)
% Average the chip sequence periodogram and apply the exact rectangular
% chip power response. Plot the positive-frequency lobe at fc + offset.
% A real passband signal also has a mirror at -fc.
B=256; w=0.5-0.5*cos(2*pi*(0:B-1)'/B);
idx=(1:B)'+(0:B/2:numel(chips)-B);
G=mean(abs(fft(chips(idx).*w,B,1)).^2,2)/sum(w.^2);
k=(-384:384).'; a=k/B;
rect=ones(size(a)); nz=(a~=0);
rect(nz)=sin(pi*a(nz))./(pi*a(nz)); rect(mod(a,1)==0 & nz)=0;
P=G(1+mod(k,B)).*rect.^2/Rc;
s.offsetHz=Rc*a; s.basebandPSD=P; s.Rc=Rc;
assert(all(P(abs(a)==1)==0) && max(P)>0);
end

function [delays,power]=tdlProfile(rmsDelay)
% TR 38.901 Table 7.7.2-3, TDL-C normalized delay and mean power.
tau=[0 .2099 .2219 .2329 .2176 .6366 .6448 .6560 .6584 .7935 .8213 ...
     .9336 1.2285 1.3083 2.1704 2.7105 4.2589 4.6003 5.4902 5.6077 ...
     6.3065 6.6374 7.0427 8.6523].';
db=[-4.4 -1.2 -3.5 -5.2 -2.5 0 -2.2 -3.9 -7.4 -7.1 -10.7 -11.1 ...
    -5.1 -6.8 -8.7 -13.2 -13.9 -13.9 -15.8 -17.1 -16 -15.7 -21.6 -22.8].';
delays=tau*rmsDelay; power=10.^(db/10); power=power/sum(power);
assert(abs(sqrt(sum(power.*(delays-sum(power.*delays)).^2))/rmsDelay-1)<0.002);
end

function [ctrl,mobile]=alignedLinks(C,p,budget)
% All three streams cross the SAME downlink. Perfect symbol timing.
% A common noise draw across the sweep and between bands removes spurious
% differences at equal received Eb/N0. Each frame uses fresh random data.
s=RandStream('mt19937ar','Seed',p.seedData);
h=RandStream('mt19937ar','Seed',p.seedChannel);
nd=numel(p.distanceM); nc=numel(p.controlDB); N=p.bits;
levels=reshape(budget.EbN0dB,nd,2);
sigma=@(dB) sqrt(.5*10.^(-dB/10));
ec=zeros(nc,2); ea=zeros(nd,2,2); ef=ea;
M=p.nAngles; nTap=numel(p.tapPower);
% A finite angular grid approximates the classical Doppler spectrum.
% Complex Gaussian weights give Rayleigh marginal amplitudes. The rotation
% in time is factored into chip and symbol terms for efficient evaluation.
for b=1:2
    nu=p.fdHz(b)*cos(pi*((1:M)-0.5)/M);
    symOsc{b}=exp(2i*pi*nu.'*((0:N-1)/p.Rb)); %#ok<AGROW>
    for q=1:2
        L=size(C{q},2); t=((1:L)-.5)'/(p.Rb*L);
        chipOsc{q,b}=exp(2i*pi*t*nu); %#ok<AGROW>
    end
end
for frame=1:p.frames
    d=2*randi(s,[0 1],3,N)-1;
    % Matched realizations across carriers and codes, independent taps.
    A=(randn(h,nTap,M)+1i*randn(h,nTap,M)).*sqrt(p.tapPower/(2*M));
    for q=1:2
        L=size(C{q},2); tx=C{q}.'*d;
        z=C{q}*tx/L;
        assert(isequal(z,d),'Aligned clean despreading failed.');
        % Unit-variance real noise at each normalized decision. Despread
        % independent chip samples, then scale to 1/(2*Eb/N0).
        g=C{q}*randn(s,L,N)/sqrt(L);
        for ii=1:nc
            ec(ii,q)=ec(ii,q)+nnz((z+sigma(p.controlDB(ii))*g>=0)~=(d>0));
        end
        for b=1:2
            zm=mobileReceiver(tx,C{q},A,chipOsc{q,b},symOsc{b},p);
            for ii=1:nd
                v=sigma(levels(ii,b))*g;
                ea(ii,b,q)=ea(ii,b,q)+nnz((z+v>=0)~=(d>0));
                ef(ii,b,q)=ef(ii,b,q)+nnz((zm+v>=0)~=(d>0));
            end
        end
    end
end
nb=3*N*p.frames;
EbN0dB=p.controlDB;
BPSKTheory=0.5*erfc(sqrt(10.^(EbN0dB/10)));
ctrl=table(EbN0dB,BPSKTheory,repmat(nb,nc,1),ec(:,1),ec(:,2),ec(:,1)/nb,ec(:,2)/nb, ...
    'VariableNames',{'EbN0dB','BPSKTheory','Bits','WalshErrors','HybridErrors','WalshBER','HybridBER'});
mobile=repmat(budget,2,1);
mobile.SF=repelem([8;124],2*nd);
mobile.Bits=repmat(nb,4*nd,1);
mobile.BPSKTheory=0.5*erfc(sqrt(10.^(mobile.EbN0dB/10)));
mobile.AWGNErrors=ea(:); mobile.AWGNBER=ea(:)/nb;
mobile.MultipathErrors=ef(:); mobile.MultipathBER=ef(:)/nb;
fprintf('Aligned downlink at 1 km\n');
disp(mobile(mobile.DistanceM==1000,{'Band','SF','EbN0dB','BPSKTheory','AWGNBER','MultipathBER'}))
end

function z=mobileReceiver(tx,C,A,chipOsc,symOsc,p)
% Rectangular matched filter. For each tap a fraction tau/Tc of the
% integration window sees the previous chip, the rest the current chip.
% Approximate each complex gain at the chip midpoint. Every tap delay
% here is shorter than a chip, even for SF 124. One-tap oracle phase
% reference per data symbol, no equalization of the delayed component.
L=size(C,2);
alpha=p.tapSeconds*(p.Rb*L);
H=chipOsc*(((1-alpha).'*A).'.*symOsc);
J=chipOsc*((alpha.'*A).'.*symOsc);
previous=reshape([0 tx(1:end-1)],size(tx));
y=H.*tx+J.*previous;
phase=angle(mean(H,1));
z=real((C*y/L).*exp(-1i*phase));
end

function T=pilotFrames(C,W,p,budget)
% Independent delayed-user experiment with the median link budget and
% AWGN. Ideal carrier lock. The delays are logical chip offsets following
% synchronization. No fast fading, oscillator drift or multipath here.
% Match report Phase 7.5 frame format, pilot templates and estimator.
s=RandStream('mt19937ar','Seed',p.seedTiming);
[K,L]=size(C); N=p.bits; n=height(budget); grid=p.lags;
T=repmat(budget,numel(p.pilots),1);
T.PilotSymbols=repelem(p.pilots(:),n);
T.Frames=repmat(p.frames,height(T),1);
T.Bits=T.Frames*K*N;
T.SuccessFrames=zeros(height(T),1); T.KnownErrors=T.SuccessFrames;
T.EstimatedErrors=T.SuccessFrames;
for j=1:numel(p.pilots)
    P=p.pilots(j); np=P*L; npad=np+max(grid);
    templates=zeros(K,np);
    for u=1:K
        templates(u,:)=kron(repmat(W(u,:),1,P/4),C(u,:));
    end
    % One row per candidate delay and user. This implements all 25
    % correlations directly on a received pilot, including noisy guard.
    bank=zeros(numel(grid)*K,npad);
    clean=zeros(npad,1);
    for u=1:K
        clean(p.delays(u)+(1:np))=clean(p.delays(u)+(1:np))+templates(u,:).';
        for i=1:numel(grid)
            bank((u-1)*numel(grid)+i,grid(i)+(1:np))=templates(u,:)/np;
        end
    end
    cleanScores=bank*clean;
    [~,ix]=max(abs(reshape(cleanScores,[],K)),[],1);
    assert(isequal(grid(ix),p.delays),'Clean timing acquisition failed.');
    noiseScores=bank*randn(s,npad,p.frames);
    rows=(j-1)*n+(1:n);
    sd=sqrt(L./(2*10.^(T.EbN0dB(rows)/10)));
    % Draw a common Gaussian realization per frame for paired conditions.
    % By linearity the noisy score equals clean score + scaled noise score.
    est=zeros(K,p.frames,n);
    for ii=1:n
        scores=reshape(cleanScores+sd(ii)*noiseScores,numel(grid),K*p.frames);
        [~,ix]=max(abs(scores),[],1);
        est(:,:,ii)=reshape(grid(ix),K,p.frames);
        T.SuccessFrames(rows(ii))=nnz(all(est(:,:,ii)==p.delays.',1));
    end
    for r=1:p.frames
        bits=randi(s,[0 1],K,N); x=zeros(1,L*N+max(grid));
        for u=1:K
            ix=p.delays(u)+(1:N*L);
            x(ix)=x(ix)+kron(2*bits(u,:)-1,C(u,:));
        end
        % Time origin here is P*L + guard. The guard excludes pilot
        % leakage into any payload window. Keep the receiver capture tail.
        w=randn(s,size(x));
        for u=1:K
            offset=reshape(est(u,r,:),1,[]);
            % Reuse the same noise and payload for both timing branches.
            % Despread only the windows actually selected by the receiver.
            for lag=unique([p.delays(u) offset])
                ix=lag+(1:L*N);
                z=C(u,:)*reshape(x(ix),L,N)/L;
                g=C(u,:)*reshape(w(ix),L,N)/L;
                if lag==p.delays(u)
                    assert(all((z>=0)==bits(u,:)),'Clean delayed payload failed.');
                    err=sum((z+sd*g>=0)~=bits(u,:),2);
                    T.KnownErrors(rows)=T.KnownErrors(rows)+err;
                    T.EstimatedErrors(rows)=T.EstimatedErrors(rows)+err.*(offset.'==lag);
                else
                    m=find(offset==lag);
                    err=sum((z+sd(m)*g>=0)~=bits(u,:),2);
                    T.EstimatedErrors(rows(m))=T.EstimatedErrors(rows(m))+err;
                end
            end
        end
    end
    fprintf('Hybrid pilot %d | %d paired frames per band and range\n',P,p.frames);
end
T.AllUserSuccess=T.SuccessFrames./T.Frames;
T.KnownBER=T.KnownErrors./T.Bits;
T.EstimatedBER=T.EstimatedErrors./T.Bits;
T.TimingPenalty=T.EstimatedBER-T.KnownBER;
T.PayloadFraction=N*L./((T.PilotSymbols+N)*L+p.guard);
ok=T.SuccessFrames==T.Frames;
assert(all(T.KnownErrors(ok)==T.EstimatedErrors(ok)));
end

function drawResults(R,out,showPlots)
p=R.settings; T=R.mobile; A=R.control; U=R.timing;
blue=[0.02 .31 .57]; orange=[.78 .285 .055]; ink=[.12 .18 .25];
colors=[blue;orange]; names={'Walsh SF 8','Walsh-Gold SF 124'};
labels={'B3  /  1842.50 MHz','n78  /  3500.01 MHz'};
marks={'o-','s--'}; sf=[8 124];

[f,t]=canvas('CDMA waveforms and transmit spectra',3,2,showPlots);
for b=1:2
    ax=panel(t,b); w=R.rf(2,b);
    plot(ax,w.timeNs,w.samples,'Color',colors(b,:),'LineWidth',1.25);
    xline(ax,0,':','Color',ink,'LineWidth',1.0);
    xlim(ax,[-3 3]); lim=ceil(max(abs(w.samples))); ylim(ax,[-lim lim]);
    title(ax,[labels{b} '   |   Hybrid chip transition']);
    xlabel(ax,'Time from chip boundary (ns)'); ylabel(ax,'RF amplitude');
    for q=1:2
        ax=panel(t,2*q+b); s=R.spectra(q); freq=p.fcHz(b)/1e6;
        db=10*log10(max(s.basebandPSD/max(s.basebandPSD),1e-8));
        plot(ax,freq+s.offsetHz/1e6,db,'Color',colors(b,:),'LineWidth',1.05);
        delta=s.Rc/1e6;
        for j=[-1 1], xline(ax,freq+j*delta,'--','Color',ink,'LineWidth',1); end
        ax.XAxis.Exponent=0;
        xticks(ax,freq+(-1:.5:1)*delta); xtickformat(ax,'%.3f');
        xlim(ax,freq+[-1.45 1.45]*delta); ylim(ax,[-60 3]); yticks(ax,-60:15:0);
        title(ax,sprintf('%s   |   %.0f kHz between first nulls',names{q},2*s.Rc/1000));
        ylabel(ax,'Relative PSD (dB)'); xlabel(ax,'RF frequency (MHz)');
    end
end
finish(f,out,'01_RF_and_spectra',showPlots);

[f,t]=canvas('Aligned CDMA links on two cellular bands',2,2,showPlots);
ax=panel(t,1); ax.YScale='log';
gridDB=linspace(min(A.EbN0dB),max(A.EbN0dB),151);
plot(ax,gridDB,.5*erfc(sqrt(10.^(gridDB/10))),'-','Color',ink,'LineWidth',1.35);
plot(ax,A.EbN0dB,positive(A.WalshBER),'o','Color',blue,'MarkerSize',7,'LineWidth',1.3);
plot(ax,A.EbN0dB,positive(A.HybridBER),'x','Color',orange,'MarkerSize',7,'LineWidth',1.5);
title(ax,'Equal received E_b/N_0   |   Both carriers');
xlabel(ax,'Per-user E_b/N_0 (dB)'); ylabel(ax,'Bit error rate');
xlim(ax,[min(A.EbN0dB)-.35 max(A.EbN0dB)+.35]);
legend(ax,[{'BPSK theory'} names],'Location','southwest','Box','off','FontSize',9);
ax=panel(t,2);
for b=1:2
    rows=R.linkBudget.Band==p.band(b);
    plot(ax,p.distanceM/1000,R.linkBudget.EbN0dB(rows),marks{b}, ...
        'Color',colors(b,:),'LineWidth',1.6,'MarkerSize',5);
end
title(ax,sprintf('Urban macro NLOS   |   %g dBm per user',p.eirpDBm));
xlabel(ax,'Horizontal distance (km)'); ylabel(ax,'Median E_b/N_0 (dB)');
axisDistance(ax,p); legend(ax,labels,'Location','northeast','Box','off','FontSize',9);
for k=1:2
    ax=panel(t,k+2);
    if k==1
        ax.YScale='log';
    else
        ylim(ax,[0 .5]); yticks(ax,0:.1:.5);
    end
    for b=1:2
        for q=1:2
            rows=T.SF==sf(q) & T.Band==p.band(b);
            if k==1, y=T.AWGNBER(rows); else, y=T.MultipathBER(rows); end
            plot(ax,p.distanceM/1000,positive(y),marks{q},'Color',colors(b,:), ...
                'LineWidth',1.35,'MarkerSize',8-3*(q-1));
        end
    end
    if k==1
        title(ax,'Path loss and AWGN');
    else
        title(ax,sprintf('Path loss, AWGN and TDL-C   |   %g km/h',p.speedKmh));
    end
    xlabel(ax,'Horizontal distance (km)'); ylabel(ax,'Bit error rate');
    axisDistance(ax,p);
    legend(ax,{'B3 Walsh','B3 hybrid','n78 Walsh','n78 hybrid'}, ...
        'Location','southeast','Box','off','FontSize',8.8);
end
finish(f,out,'02_Aligned_BER',showPlots);

[f,t]=canvas('Delayed hybrid CDMA with carrier lock and AWGN',2,2,showPlots);
for b=1:2
    ax=panel(t,b); a2=panel(t,2+b);
    for j=1:numel(p.pilots)
        rows=U.Band==p.band(b) & U.PilotSymbols==p.pilots(j);
        plot(ax,p.distanceM/1000,100*U.AllUserSuccess(rows),marks{j}, ...
            'Color',colors(j,:),'LineWidth',1.6,'MarkerSize',8-3*(j-1));
        plot(a2,p.distanceM/1000,100*U.TimingPenalty(rows),marks{j}, ...
            'Color',colors(j,:),'LineWidth',1.6,'MarkerSize',8-3*(j-1));
    end
    axisDistance(ax,p); axisDistance(a2,p);
    title(ax,[labels{b} '   |   Pilot acquisition']);
    title(a2,[labels{b} '   |   Cost of timing errors']);
    ylim(ax,[-3 105]); yticks(ax,0:20:100);
    m=max([1;100*U.TimingPenalty]); lo=min([-.025*m;100*U.TimingPenalty]);
    ylim(a2,[lo-.02*m m*1.12]);
    xlabel(ax,'Horizontal distance (km)'); ylabel(ax,'All three delays correct (%)');
    xlabel(a2,'Horizontal distance (km)'); ylabel(a2,'Extra BER (percentage points)');
    key=cellstr(compose('%d-symbol pilot',p.pilots));
    legend(ax,key,'Location','southwest','Box','off','FontSize',9);
    legend(a2,key,'Location','northwest','Box','off','FontSize',9);
end
finish(f,out,'03_Hybrid_timing',showPlots);
end

function y=positive(y)
% A measured zero cannot be represented on a logarithmic axis.
y(y<=0)=NaN;
end

function [f,t]=canvas(name,n,m,showPlots)
vis='off'; if showPlots, vis='on'; end
f=figure('Visible',vis,'Color','w','Name',name,'NumberTitle','off', ...
    'Units','pixels','Position',[70 70 1080 690+175*(n-2)],'InvertHardcopy','off');
t=tiledlayout(f,n,m,'TileSpacing','compact','Padding','compact');
title(t,name,'FontName','Arial','FontSize',16,'Color',[.075 .16 .25],'FontWeight','bold');
end

function a=panel(t,k)
a=nexttile(t,k);
hold(a,'on'); box(a,'on'); grid(a,'on');
set(a,'FontName','Arial','FontSize',10,'TitleFontSizeMultiplier',1.07, ...
    'LineWidth',.7,'TickDir','in','Color','w','XColor',[.12 .18 .25], ...
    'YColor',[.12 .18 .25],'GridAlpha',.14,'MinorGridAlpha',.045);
end

function axisDistance(a,p)
d=p.distanceM/1000;
xlim(a,[min(d)-.03 max(d)+.03]); xticks(a,d);
end

function finish(f,out,name,showPlots)
drawnow;
exportgraphics(f,fullfile(out,[name '.png']),'Resolution',210,'BackgroundColor','white');
savefig(f,fullfile(out,[name '.fig']));
if ~showPlots, close(f); end
end

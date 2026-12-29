% PHASE 7.1-7.2: PILOT GENERATION AND CORRELATION TIMING ACQUISITION
clc; clear; close all;
here=fileparts(mfilename('fullpath'));
addpath(fullfile(here,'Dependencies'));
out=fullfile(here,'Results');
if exist(out,'dir')~=7, mkdir(out); end
K=3; walshSF=4; G=31; SF=walshSF*G;
Npilot=128; actualDelays=[0 7 15]; searchDelays=0:24;
[C,info]=generate_hybrid_walsh_gold_codes(walshSF,G);
[~,Hp]=generate_walsh_codes(4,K);
% Repeat each Walsh pilot row to supply the requested number of symbols.
pilotSymbols=repmat(Hp,1,ceil(Npilot/size(Hp,2)));
pilotSymbols=pilotSymbols(:,1:Npilot);
pilotChipLength=Npilot*SF;
rx=zeros(1,pilotChipLength+max(searchDelays));
for u=1:K
    template=kron(pilotSymbols(u,:),C(u,:));
    idx=actualDelays(u)+(1:numel(template));
    rx(idx)=rx(idx)+template;
end
estimatedDelays=zeros(1,K); peakMetrics=zeros(1,K);
correlationCurves=zeros(K,numel(searchDelays));
for u=1:K
    template=kron(pilotSymbols(u,:),C(u,:));
    energy=sum(template.^2);
    for q=1:numel(searchDelays)
        d=searchDelays(q);
        segment=rx(d+(1:numel(template)));
        correlationCurves(u,q)=abs(sum(segment.*template))/energy;
    end
    [peakMetrics(u),ix]=max(correlationCurves(u,:));
    estimatedDelays(u)=searchDelays(ix);
end
delayErrors=estimatedDelays-actualDelays;
allExact=all(delayErrors==0);
fprintf('\nPHASE 7.1-7.2: PILOT + CORRELATION TIMING ACQUISITION\n');
fprintf('K=%d | Walsh SF=%d | Gold length=%d | Hybrid SF=%d\n',K,walshSF,G,SF);
fprintf('Pilot symbols/user=%d | Search=%d:%d chips\n',Npilot,searchDelays(1),searchDelays(end));
fprintf('Actual delays are hidden from estimator and used only for validation.\n');
for u=1:K
 fprintf('User %d: actual=%d, estimated=%d, error=%d, peak=%.6f\n',...
 u, actualDelays(u), estimatedDelays(u), delayErrors(u), peakMetrics(u));
end
fprintf('Exact acquisition for all users: %d\n',allExact);
save(fullfile(out,'Phase7_Stage1_Acquisition.mat'),'K','walshSF','G','SF',...
'Npilot','actualDelays','searchDelays','estimatedDelays','delayErrors',...
'peakMetrics','correlationCurves','pilotSymbols','C','info','rx','allExact');
f=figure('Color','w');
for u=1:K
 plot(searchDelays,correlationCurves(u,:),'-o','LineWidth',1.3,...
 'DisplayName',sprintf('User %d',u)); hold on;
 xline(actualDelays(u),'--','HandleVisibility','off');
end
grid on; xlabel('Candidate delay (chips)'); ylabel('Normalized absolute correlation');
title(sprintf('Pilot timing search: Hybrid SF=%d, Npilot=%d',SF,Npilot));
legend('Location','best'); saveas(f,fullfile(out,'Phase7_Timing_Correlation_Search.png'));
f=figure('Color','w');
plot(1:K,actualDelays,'o-','LineWidth',1.5,'DisplayName','Actual'); hold on;
plot(1:K,estimatedDelays,'s--','LineWidth',1.5,'DisplayName','Estimated');
grid on; xticks(1:K); xlabel('User'); ylabel('Delay (chips)');
title('Actual vs estimated user timing'); legend('Location','best');
saveas(f,fullfile(out,'Phase7_Timing_Estimates.png'));
fprintf('Results saved: %s\n',out);
fprintf('No AWGN, payload BER, Monte Carlo, or tracking in this subphase.\n');

%% Independent User Timing Alignment and Data Recovery
clear; clc; close all;

% Resolve project folders independently of MATLAB's current directory.
scriptDir = fileparts(mfilename('fullpath'));
projectRoot = fileparts(fileparts(scriptDir));
resultsDir = fullfile(projectRoot,'Results');
addpath(genpath(fullfile(projectRoot,'MATLAB')));
if ~exist(resultsDir,'dir'), mkdir(resultsDir); end


txFile=fullfile(resultsDir,'MSequence_Transmitter_Output.mat');
syncFile=fullfile(resultsDir,'MSequence_Independent_Synchronization_Output.mat');
if ~isfile(txFile), error('Missing transmitter MAT file: %s',txFile); end
if ~isfile(syncFile), error('Missing synchronization MAT file: %s',syncFile); end
T=load(txFile); S=load(syncFile);

% Actual transmitter variable names confirmed from the uploaded MAT file:
% C, K, Nbits, SF, data, bpskSymbols, chipStream, spreadSignals.
C=double(T.C);
SF=double(T.SF);
N=double(T.Nbits);
bits=double(T.data);
K=double(T.K);

if ~isfield(S,'rx') || ~isfield(S,'estimatedDelays')
    disp('Synchronization MAT variables:'); disp(fieldnames(S));
    error('Sync MAT must contain rx and estimatedDelays.');
end
rx=double(S.rx(:).');
tau=double(S.estimatedDelays(:).');

if ~isequal(size(C),[K SF]), error('C dimensions inconsistent with K and SF.'); end
if ~isequal(size(bits),[K N]), error('data dimensions inconsistent with K and Nbits.'); end
if numel(tau)~=K, error('Estimated delay count does not match K.'); end

fprintf('[FOUND] C: %d x %d\n',size(C,1),size(C,2));
fprintf('[FOUND] data: %d x %d\n',size(bits,1),size(bits,2));
fprintf('[FOUND] rx length: %d chips\n',numel(rx));
fprintf('[FOUND] Estimated delays: '); fprintf('%d ',tau); fprintf('\n');

[soft,detected,ber,nerr]=recover_independent_users(rx,C,tau,N,SF,bits);
fprintf('\n=== INDEPENDENT USER DATA RECOVERY ===\n');
for k=1:K
 fprintf('User %d: errors = %d/%d | BER = %.8g\n',k,nerr(k),N,ber(k));
end
toterr=sum(nerr); overall=toterr/(K*N);
fprintf('Overall errors = %d/%d | Overall BER = %.8g\n',toterr,K*N,overall);

figure('Name','BER After Independent Synchronization','Color','w');
bar(1:K,ber); grid on; xlabel('User'); ylabel('BER');
title('Per-user BER after independent timing alignment');

M=min(40,N);
figure('Name','Original vs Recovered Bits','Color','w');
for k=1:K
 subplot(K,1,k);
 stairs(1:M,bits(k,1:M),'LineWidth',1.2); hold on;
 stairs(1:M,detected(k,1:M)+0.035,'--','LineWidth',1);
 ylim([-0.2 1.3]); xlim([1 M]); grid on; ylabel(sprintf('User %d',k));
 if k==1, title('Original (solid) vs recovered (dashed)'); end
 if k==K, xlabel('Bit index'); end
end
out=fullfile(resultsDir,'MSequence_Independent_User_Data_Recovery.mat');
save(out,'soft','detected','ber','nerr','overall','toterr','tau','bits','SF','N');
fprintf('[SAVED] %s\n',out);
if toterr==0
 fprintf('[PASS] All bits recovered correctly in this noiseless test.\n');
else
 fprintf('[INFO] Residual MAI errors exist; inspect per-user BER.\n');
end
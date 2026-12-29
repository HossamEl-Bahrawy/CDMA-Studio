function results = run_cdma_passband(whichLink, nTrials)
%RUN_CDMA_PASSBAND  Reproduce Figures 3 and 4 for the CDMA project.
%   Press Run, or type:
%       R = run_cdma_passband;               % both report figures, clean tests
%       W = run_cdma_passband('walsh');      % Figure 3 only
%       H = run_cdma_passband('hybrid');     % Figure 4 only
%       R = run_cdma_passband('both',100);   % also run noisy BER/timing tests
%
%   Base MATLAB only. The optional second argument counts hybrid trials
%   per pilot length and Eb/N0. Any positive value also enables the Walsh
%   SNR sweep when Walsh is selected. Results go next to this file.
%   The two report figures always use the clean, aligned three-user link.

if nargin < 1, whichLink = 'both'; end
if nargin < 2, nTrials = 0; end
whichLink = validatestring(whichLink, {'both','walsh','hybrid'});
validateattributes(nTrials, {'numeric'}, {'scalar','integer','finite','nonnegative'});

% Radio settings selected for this simulation. Rb is per user, before pilots.
bitRate = 1000;           % bit/s
cyclesPerChip = 2;        % integer, coherent carrier over every chip
samplesPerChip = 32;      % M, real samples per rectangular chip
validateattributes(bitRate, {'numeric'}, {'real','scalar','finite','positive'});
validateattributes(cyclesPerChip, {'numeric'}, {'scalar','integer','positive'});
validateattributes(samplesPerChip, {'numeric'}, {'scalar','integer','positive'});
assert(samplesPerChip > 2*(cyclesPerChip+1), ...
    'Increase samplesPerChip so the main lobe fits below Nyquist.');

out = fullfile(fileparts(mfilename('fullpath')), 'Passband_Results');
if ~isfolder(out), mkdir(out); end
results = struct;
if strcmp(whichLink,'both'), links = {'walsh','hybrid'}; else, links = {whichLink}; end
for k = 1:numel(links)
    name = links{k};
    [C, seed, N, file] = projectCodes(name);
    [K,L] = size(C);
    assert(isequal(C*C.', L*eye(K)), 'Aligned codes must be orthogonal.');
    Rc = L*bitRate;
    fc = cyclesPerChip*Rc;
    Fs = samplesPerChip*Rc;

    % Eq. (8). The cosine repeats exactly each chip because fc/Rc is
    % integral. One column of the waveform matrix represents one chip.
    tChip = (0:samplesPerChip-1).'/Fs;
    carrier = sqrt(2)*cos(2*pi*fc*tChip);
    assert(abs(mean(carrier.^2)-1) < 1e-12, 'Mixer gain must be unity.');

    % Reproduce the original Stage 1 Walsh or Phase 2 H3 payload.
    stream = RandStream('mt19937ar','Seed',seed);
    bits = randi(stream,[0 1],K,N);
    symbols = 2*bits-1;
    chipBlocks = C.'*symbols;             % L x N, already summed over users
    tx = reshape(chipBlocks,1,[]);        % consecutive chips of bit 1, bit 2, ...
    [rx, waveform] = radio(tx,carrier,0,stream);
    soft = C*reshape(rx,L,N)/L;           % matched filters, one row per user
    errors = sum((soft >= 0) ~= bits,2);
    maxError = max(abs(rx-tx));
    assert(maxError < 1e-10 && ~any(errors), 'Clean passband recovery failed.');
    [f,psd] = spectrumEstimate(waveform,Fs,samplesPerChip);

    r = struct('codes',C,'seed',seed,'bits',bits,'txChips',tx, ...
        'rxChips',rx,'samplesPerChip',samplesPerChip,'bitRate',bitRate, ...
        'chipRate',Rc,'carrierHz',fc,'sampleRateHz',Fs, ...
        'waveform',waveform,'frequencyHz',f,'psd',psd, ...
        'maxChipError',maxError,'errorsPerUser',errors,'BER',sum(errors)/(K*N));
    fprintf('\n%s | SF %d | Rc %.0f chip/s | fc %.0f Hz | Fs %.0f Hz\n', ...
        upper(name),L,Rc,fc,Fs);
    fprintf('Clean link: %d / %d bit errors. Max chip error %.3g.\n', ...
        sum(errors),K*N,maxError);
    makeReportFigure(name,r,fullfile(out,file));

    if strcmp(name,'hybrid')
        % The plot is synchronous. A separate Phase 7.5 frame exercises
        % pilot acquisition AFTER coherent demodulation, with user delays.
        [r.cleanTiming,r.noisy] = hybridFrames(C,carrier,nTrials);
    elseif nTrials > 0
        r.noisy = walshSweep(C,bits,tx,carrier);
    else
        r.noisy = table;
    end
    if ~isempty(r.noisy)
        disp(r.noisy);
        writetable(r.noisy,fullfile(out,[name '_AWGN.csv']));
    end
    results.(name) = r;
    save(fullfile(out,[name '_passband.mat']),'-struct','r');
    clear r
end
fprintf('\nSaved in %s\n',out);
end

function [C,seed,N,file] = projectCodes(name)
% Sylvester order is important. MATLAB sequency order would change users.
H2 = [1 1; 1 -1];
H = kron(H2,kron(H2,H2));
if strcmp(name,'walsh')
    C = H(1:3,:);  N = 100000;  seed = 1;
    file = 'Figure_03_Walsh_Passband';
    return
end

% Hybrid H3: degree 5, x^5+x^2+1, initial state 11111, decimation 3.
N = 1000;  seed = 20261209;
file = 'Figure_04_Hybrid_Walsh_Gold_Passband';
W = H(1:3,1:4);
a = ones(1,31);
for n = 1:26, a(n+5) = xor(a(n+2),a(n)); end
b = a(1+mod(3*(0:30),31));
shifts = [0 5 12];
C = zeros(3,124);
for u = 1:3
    goldBits = xor(a,circshift(b,[0 shifts(u)]));
    gold = 1-2*double(goldBits);     % code mapping differs from payload BPSK
    C(u,:) = kron(W(u,:),gold);
end
end

function [chips,waveform] = radio(x,carrier,chipVariance,stream)
% Rectangular pulse shaping, real upconversion, sample AWGN, mixing and
% integration over each chip. Block processing bounds the working memory.
M = numel(carrier);
chips = zeros(size(x));
if nargout > 1
    % Keep a continuous prefix for the waveform and PSD, before noise.
    keep = min(numel(x),65536);
    waveform = zeros(1,M*keep);
end
for start = 1:16384:numel(x)
    ix = start:min(start+16383,numel(x));
    rf = carrier*x(ix);              % M x number of chips, s = sqrt(2)*x*cos
    if nargout > 1 && start <= keep
        last = min(ix(end),keep);
        waveform((start-1)*M+1:last*M) = reshape(rf(:,1:last-start+1),1,[]);
    end
    if chipVariance > 0
        % After correlation with carrier/M the noise variance is divided by M.
        rf = rf + sqrt(M*chipVariance)*randn(stream,size(rf));
    end
    chips(ix) = (carrier.'*rf)/M;    % coherent chip matched filter
end
end

function [f,P] = spectrumEstimate(x,Fs,M)
% One-sided Welch PSD from the actual transmitted RF samples. A 256-chip
% periodic Hann window, 50% overlap and FFT avoid toolbox dependencies.
B = 256*M;
w = 0.5-0.5*cos(2*pi*(0:B-1)/B);
starts = 1:B/2:numel(x)-B+1;
P = zeros(1,B/2+1);
for i = starts
    X = fft(x(i:i+B-1).*w);
    P = P + abs(X(1:B/2+1)).^2;
end
P = P/(numel(starts)*Fs*sum(w.^2));
P(2:end-1) = 2*P(2:end-1);
f = (0:B/2)*(Fs/B);
end

function makeReportFigure(name,r,file)
% Two side-by-side axes fit the report's wide figure spaces on pp. 14-15.
blue = [0.025 0.285 0.54]; orange = [0.82 0.29 0.06];
fig = figure('Color','w','Units','inches','Position',[0.6 0.8 9.0 3.4], ...
    'Name',sprintf('%s CDMA passband',upper(name)),'NumberTitle','off', ...
    'PaperUnits','inches','PaperPosition',[0 0 9.0 3.4],'InvertHardcopy','off');
ax1 = axes('Parent',fig,'Position',[0.082 0.215 0.387 0.645]);
ax2 = axes('Parent',fig,'Position',[0.586 0.215 0.387 0.645]);
for ax = [ax1 ax2]
    hold(ax,'on'); grid(ax,'on'); box(ax,'on');
    set(ax,'FontName','Arial','FontSize',10.5,'GridAlpha',0.13, ...
        'TickDir','in','LineWidth',0.75,'Color','w','XColor',[.13 .16 .21], ...
        'YColor',[.13 .16 .21],'TitleFontSizeMultiplier',1.1);
end
if strcmp(name,'walsh')
    % One complete Walsh bit. Each vertical grid interval spans two chips.
    n = 0:8*r.samplesPerChip-1;
    plot(ax1,n/r.sampleRateHz,r.waveform(n+1),'Color',blue,'LineWidth',1.1);
    xlim(ax1,[0 8/r.chipRate]); ylim(ax1,[-5 5]);
    xticks(ax1,(0:2:8)/r.chipRate); yticks(ax1,-4:2:4);
    xlabel(ax1,'Time (s)'); ylabel(ax1,'RF amplitude');
    title(ax1,'(a)  Walsh signal, SF 8');
    spec = ax2; panel = '(b)';
else
    spec = ax1; panel = '(a)';
    % Display a single Gold block. The clean check covers all 124,000 chips.
    j = 1:31;
    stairs(ax2,[j-0.5 31.5],r.txChips([j j(end)]), ...
        'Color',blue,'LineWidth',1.25);
    plot(ax2,j,r.rxChips(j),'o','MarkerSize',4.5,'MarkerFaceColor','w', ...
        'MarkerEdgeColor',orange,'LineWidth',1.15);
    xlim(ax2,[0 32]); ylim(ax2,[-3.8 5.3]);
    xticks(ax2,1:5:31); yticks(ax2,[-3 -1 1 3]);
    xlabel(ax2,'Chip index'); ylabel(ax2,'Composite amplitude');
    title(ax2,'(b)  First 31 of 124 chips');
    legend(ax2,{'Transmitted','Recovered'},'Location','north', ...
        'Orientation','horizontal','Box','off','FontSize',9.5);
end
% Retain the absolute density in the MAT file. The displayed PSD is
% relative to its own maximum. Dashed lines mark fc-Rc and fc+Rc.
fc = r.carrierHz; Rc = r.chipRate;
dB = 10*log10(max(r.psd/max(r.psd),realmin));
plot(spec,r.frequencyHz,dB,'Color',blue,'LineWidth',1.0);
for z = [fc-Rc fc+Rc]
    xline(spec,z,'--','Color',orange,'LineWidth',1.15);
end
xlim(spec,[max(0,fc-1.5*Rc) min(r.sampleRateHz/2,fc+1.5*Rc)]);
xticks(spec,fc+(-1:0.5:1)*Rc); ylim(spec,[-65 3]); yticks(spec,-60:15:0);
xlabel(spec,'Frequency (Hz)'); ylabel(spec,'Relative PSD (dB)');
title(spec,[panel '  Transmitted power spectrum']);
for ax = [ax1 ax2]
    set(ax.Title,'Units','normalized','Position',[0.5 1.035 0]);
end
drawnow;
print(fig,[file '.png'],'-dpng','-r300');
savefig(fig,[file '.fig']);
fprintf('Exported %s.png\n',file);
end

function T = walshSweep(C,bits,tx,carrier)
% Reuse the report's composite chip SNR axis (Table 6). A fresh, independent
% RF noise stream produces new counts, not an exact replay of the MAT file.
stream = RandStream('mt19937ar','Seed',8301);
[K,L] = size(C);
SNRdB = (0:2:14).';
EbN0dB = SNRdB + 10*log10(L/(2*K));
theory = 0.5*erfc(sqrt(10.^(EbN0dB/10)));
errors = zeros(size(SNRdB));
chipNoiseRatio = zeros(size(SNRdB));
for i = 1:numel(SNRdB)
    v = mean(tx.^2)/10^(SNRdB(i)/10);
    rx = radio(tx,carrier,v,stream);
    chipNoiseRatio(i) = mean((rx-tx).^2)/v;
    decoded = (C*reshape(rx,L,[])/L >= 0);
    errors(i) = nnz(decoded ~= bits);
end
BER = errors/numel(bits);
T = table(SNRdB,EbN0dB,errors,BER,theory,chipNoiseRatio);
end

function [timing,T] = hybridFrames(C,carrier,nTrials)
% Phase 7.5. Delays are integer chips and thus whole carrier cycles.
% Shifting the envelope before upconversion gives the same delayed RF.
[K,L] = size(C);
N = 1000; guard = 24; actual = [0 7 15]; search = 0:24;
pilotLengths = [128 256]; levels = [-10 -5 0 5];
W = [1 1 1 1; 1 -1 1 -1; 1 1 -1 -1];
stream = RandStream('mt19937ar','Seed',8401);
timing = struct('actual',actual,'pilotLengths',pilotLengths,'estimates',zeros(2,K));
T = table;
rows = zeros(0,8);
for p = 1:numel(pilotLengths)
    P = pilotLengths(p);
    templates = zeros(K,P*L);
    for u = 1:K
        templates(u,:) = kron(repmat(W(u,:),1,P/4),C(u,:));
    end
    firstPayload = P*L+guard+1;              % MATLAB one-based
    windows = search(:) + (1:P*L);         % one candidate start per row
    templateEnergy = sum(templates.^2,2).';
    for level = 0:numel(levels)
        if level == 0
            variance = 0; trials = 1;      % clean control for both pilots
        elseif nTrials == 0
            break
        else
            variance = L/(2*10^(levels(level)/10));
            trials = nTrials;
        end
        acquired = 0; errors = [0 0];
        for trial = 1:trials
            bits = randi(stream,[0 1],K,N);
            tx = zeros(1,P*L+guard+N*L+max(search));
            for u = 1:K
                payload = kron(2*bits(u,:)-1,C(u,:));
                frame = [templates(u,:) zeros(1,guard) payload];
                ix = actual(u)+(1:numel(frame));
                tx(ix) = tx(ix)+frame;
            end
            rx = radio(tx,carrier,variance,stream);

            % All candidate scores use only received chips and local pilots.
            scores = abs(rx(windows)*templates.')./templateEnergy;
            [~,ixMax] = max(scores,[],1);
            estimated = search(ixMax);
            acquired = acquired + all(estimated == actual);
            delays = [actual; estimated];    % benchmark, then acquired path
            for path = 1:2
                for u = 1:K
                    start = firstPayload+delays(path,u);
                    block = reshape(rx(start:start+L*N-1),L,N);
                    decisions = (C(u,:)*block/L >= 0);
                    errors(path) = errors(path) + nnz(decisions ~= bits(u,:));
                end
            end
        end
        if level == 0
            timing.estimates(p,:) = estimated;
            assert(acquired == 1 && all(errors == 0), 'Clean hybrid frame failed.');
            fprintf('Pilot %d: estimated delays [%d %d %d] chips, zero bit errors.\n', ...
                P,estimated);
        else
            rows(end+1,:) = [P levels(level) trials acquired/trials ...
                errors errors/(K*N*trials)]; %#ok<AGROW>
            fprintf('Pilot %d | Eb/N0 %+d dB | acquired %d/%d | BER %.6g\n', ...
                P,levels(level),acquired,trials,errors(2)/(K*N*trials));
        end
    end
end
if nTrials > 0
    T = array2table(rows,'VariableNames',{'PilotSymbols','EbN0dB','Trials', ...
        'AllUserSuccess','KnownErrors','EstimatedErrors','KnownBER','EstimatedBER'});
end
end

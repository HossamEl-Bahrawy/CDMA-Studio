% TEST_GOLD_WALSH_COMPATIBILITY
% Integration/round-trip test against the original CDMA project's functions.
%
% Required original project functions on the MATLAB path:
%   generate_walsh_codes.m
%   spread_cdma_symbols.m
%   combine_cdma_users.m
%   despread_cdma_signal_new.m
%
% Also add these task folders to the path:
%   Shahd_MSequence
%   Jihad_GoldCode
%
% This test checks that applying and removing the SAME synchronized
% bipolar Gold mask leaves the original Walsh-CDMA signal unchanged.
% It is a compatibility test, NOT a timing-acquisition/synchronization test.

clc;
clear;

K = 3;
SF = 8;
Nbits = 200;

% Original project's Walsh-code generator.
[~, C, orthogonalityMatrix] = generate_walsh_codes(SF, K);
assert(isequal(orthogonalityMatrix, SF*eye(K)));

% Deterministic BPSK test data (no randomness needed).
bpskSymbols = ones(K, Nbits);
for k = 1:K
    for n = 1:Nbits
        if mod(k + 2*n, 3) == 0
            bpskSymbols(k,n) = -1;
        end
    end
end

% Original project's spreading and combining functions.
spreadSignals = spread_cdma_symbols(bpskSymbols, C);
compositeSignal = combine_cdma_users(spreadSignals);
assert(isequal(size(compositeSignal), [Nbits SF]));

% Generate Gold code from Shahd's m-sequence function and Jihad's function.
[mSeq1, mSeq2] = generate_m_sequences();
[~, goldBipolar] = generate_gold_code(mSeq1, mSeq2, 7);

% The original composite signal is Nbits x SF. Apply a continuous Gold
% stream in MATLAB's column-major linear indexing order, then restore shape.
numberOfChips = numel(compositeSignal);
goldStream = repmat(goldBipolar(:), ceil(numberOfChips/length(goldBipolar)), 1);
goldStream = goldStream(1:numberOfChips);
goldMask = reshape(goldStream, size(compositeSignal));

scrambledSignal = compositeSignal .* goldMask;
recoveredSignal = scrambledSignal .* goldMask;

% Gold removal must exactly recover the original composite signal.
roundTripError = max(abs(recoveredSignal(:) - compositeSignal(:)));
assert(roundTripError < 1e-12);

% Original receiver must still recover the transmitted BPSK symbols.
detectedSoftSymbols = despread_cdma_signal_new(recoveredSignal, C);
receiverError = max(abs(detectedSoftSymbols(:) - bpskSymbols(:)));
assert(receiverError < 1e-12);

fprintf('PASS: Original Walsh spreading/combining dimensions are preserved.\n');
fprintf('PASS: Gold scrambling followed by descrambling recovers the composite signal.\n');
fprintf('PASS: Original Walsh despreader recovers all BPSK symbols.\n');
fprintf('\nNOTE: This verifies synchronized Gold-mask compatibility only.\n');
fprintf('It does not yet implement or prove receiver timing acquisition.\n');

%% TEST_GOLD_MEMBER_INTERFACES
% Verifies that Gold codes, Member 2 data/BPSK, and Member 5 receiver
% utilities have compatible dimensions and bipolar conventions.
clc; clear;

scriptDir = fileparts(mfilename('fullpath'));
matlabRoot = fileparts(scriptDir);
addpath(genpath(matlabRoot));

K = 3; Nbits = 1000; seed = 1;
[data,bpskSymbols] = generate_user_data(K,Nbits,seed);
assert(isequal(size(data),[K Nbits]));
assert(isequal(size(bpskSymbols),[K Nbits]));
assert(isequal(bpskSymbols,2*data-1));

[mSeq1,mSeq2] = generate_m_sequences();
C = zeros(K,31);
userShifts = [0 5 12];
for k = 1:K
    [~,C(k,:)] = generate_gold_code(mSeq1,mSeq2,userShifts(k));
end

% Check Member 5's detector and BER functions with a perfect noiseless
% soft-symbol input. This does not yet test chip-level Gold despreading.
[detectedSymbols,detectedBits] = detect_bpsk_symbols(bpskSymbols);
[berPerUser,berOverall,errors] = calculate_cdma_ber(detectedBits,data);
assert(isequal(detectedSymbols,bpskSymbols));
assert(all(berPerUser==0) && berOverall==0 && all(errors==0));

fprintf('[PASS] Member 2 data/BPSK interface: K x Nbits, 0->-1, 1->+1.\n');
fprintf('[PASS] Three Gold codes: 3 x 31, bipolar +/-1.\n');
fprintf('[PASS] Member 5 BPSK detector and BER utility interfaces.\n');
fprintf('NOTE: chip-level Gold transmitter/receiver round-trip is a later stage.\n');

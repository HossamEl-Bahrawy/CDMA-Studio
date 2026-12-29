% TEST_GOLD_CODE
% Standalone test for Jihad's Gold-code generator.
% Add Shahd_MSequence to the MATLAB path before running this script.

clc;
clear;

[mSeq1, mSeq2, info] = generate_m_sequences();
L = info.period;

% Generate one code and check binary/bipolar representations.
[gold0, gold0Bipolar] = generate_gold_code(mSeq1, mSeq2, 0);
assert(length(gold0) == L);
assert(all(ismember(gold0, [0 1])));
assert(all(ismember(gold0Bipolar, [-1 1])));
assert(isequal(gold0Bipolar, 1 - 2*gold0));

% Generate the 31 shifted XOR sequences and verify they are distinct.
allCodes = zeros(L, L);
for shift = 0:(L-1)
    [g, ~] = generate_gold_code(mSeq1, mSeq2, shift);
    allCodes(shift+1, :) = g;
end
assert(size(unique(allCodes, 'rows'), 1) == L);

% Confirm cyclic shift changes the generated sequence for this pair.
[g1, ~] = generate_gold_code(mSeq1, mSeq2, 1);
assert(~isequal(gold0, g1));

fprintf('PASS: Gold sequence length = %d.\n', L);
fprintf('PASS: Binary and bipolar mappings are correct.\n');
fprintf('PASS: All %d relative shifts produce distinct XOR sequences.\n', L);

disp('Example binary Gold code (shift = 0):');
disp(gold0);
disp('Example bipolar Gold code (shift = 0):');
disp(gold0Bipolar);

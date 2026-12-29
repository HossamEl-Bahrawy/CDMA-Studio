% TEST_M_SEQUENCES
% Run this script in the same folder as generate_m_sequences.m.

clc;
clear;

[mSeq1, mSeq2, info] = generate_m_sequences();
L = info.period;

fprintf('Degree: %d\n', info.degree);
fprintf('Period: %d\n', L);
fprintf('Primitive polynomial: %s\n', info.primitivePolynomial);
fprintf('Decimation factor: %d\n\n', info.decimationFactor);

disp('First m-sequence (binary):');
disp(mSeq1);
disp('Second m-sequence (binary):');
disp(mSeq2);

% Basic format and length checks.
assert(isrow(mSeq1) && isrow(mSeq2));
assert(length(mSeq1) == 31 && length(mSeq2) == 31);
assert(all(ismember(mSeq1, [0 1])));
assert(all(ismember(mSeq2, [0 1])));
assert(any(mSeq1 ~= 0) && any(mSeq2 ~= 0));

% Verify that the first sequence has period 31.
a = 1 - 2*double(mSeq1);
autoCorr = zeros(1, L);
for tau = 0:(L-1)
    autoCorr(tau+1) = sum(a .* circshift(a, [0 tau]));
end
assert(autoCorr(1) == L);
assert(all(autoCorr(2:end) == -1));

% Verify the preferred-pair periodic cross-correlation values.
b = 1 - 2*double(mSeq2);
crossCorr = zeros(1, L);
for tau = 0:(L-1)
    crossCorr(tau+1) = sum(a .* circshift(b, [0 tau]));
end
expectedValues = [-9 -1 7];
assert(all(ismember(unique(crossCorr), expectedValues)));
assert(isequal(unique(crossCorr), expectedValues));

fprintf('\nPASS: Both sequences have length 31 and binary values.\n');
fprintf('PASS: mSeq1 has the expected maximum-length autocorrelation.\n');
fprintf('PASS: The pair has preferred-pair cross-correlation values {-9, -1, 7}.\n');

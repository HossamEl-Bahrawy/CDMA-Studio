%% TEST_SPREAD_CDMA_SYMBOLS
% Unit and integration tests for spread_cdma_symbols.m
% (Member 3 - CDMA Spreading).
%
% Test data (integrated Stage 1 chain):
%   C - Member 1: generate_walsh_codes(SF, K). Checked against the agreed
%       rows 1-3 of H8 before use.
%   B - Member 2: generate_user_data(K, Nbits, seed) with seed = 1.
%   If a member's folder is not found next to Member_3_CDMA_Spreading, the
%   script falls back to the hard-coded H8 rows / a +/-1 test fixture and
%   says so in the output.

clc; clear; close all;

fprintf('==========================================\n');
fprintf(' MEMBER 3 - CDMA SPREADING FUNCTION TESTS\n');
fprintf('==========================================\n\n');

[hasMember1, hasMember2] = add_project_paths();

%% Shared configuration (agreed Stage 1 parameters)
K     = 3;
SF    = 8;
Nbits = 1000;
seed  = 1;

% Reference Walsh codes: rows 1, 2, 3 of the Sylvester Hadamard matrix H8
C_ref = [ 1  1  1  1  1  1  1  1;     % User 1
          1 -1  1 -1  1 -1  1 -1;     % User 2
          1  1 -1 -1  1  1 -1 -1 ];   % User 3

if hasMember1
    [~, C, ~] = generate_walsh_codes(SF, K);
    assert(isequal(C, C_ref), ...
        'Member 1 Walsh codes differ from the agreed rows 1-3 of H8.');
    fprintf('Walsh codes source : Member 1 generate_walsh_codes (matches H8 rows 1-3)\n');
else
    C = C_ref;
    fprintf('Walsh codes source : hard-coded H8 rows 1-3 (Member 1 folder not found)\n');
end

if hasMember2
    [data, B] = generate_user_data(K, Nbits, seed);
    assert(isequal(B, 2 * data - 1), 'Member 2 BPSK mapping is not 0->-1, 1->+1.');
    fprintf('BPSK symbols source: Member 2 generate_user_data (seed = %d)\n\n', seed);
else
    rng(3);
    B = 2 * (rand(K, Nbits) > 0.5) - 1;
    fprintf('BPSK symbols source: test fixture (Member 2 folder not found)\n\n');
end

% Both symbol values must occur for every user, otherwise Tests 4-5 are empty
for k = 1:K
    assert(any(B(k, :) == 1) && any(B(k, :) == -1), ...
        'User %d input does not contain both +1 and -1 symbols.', k);
end

% Run the function under test
S = spread_cdma_symbols(B, C);

%% Test 1 - Output dimensions
assert(isequal(size(S), [K, Nbits, SF]), ...
    'Test 1 failed: size(S) is [%s], expected [3 1000 8].', num2str(size(S)));
fprintf('Test 1 - Output dimensions [3 1000 8] : PASSED\n');

%% Test 2 - Every chip is -1 or +1
assert(all(S(:) == 1 | S(:) == -1), ...
    'Test 2 failed: output contains values other than -1 or +1.');
fprintf('Test 2 - All chips in {-1,+1} : PASSED\n');

%% Test 3 - Every element obeys S(k,n,i) = B(k,n) * C(k,i)
mismatches = 0;
for k = 1:K
    for n = 1:Nbits
        for i = 1:SF
            if S(k, n, i) ~= B(k, n) * C(k, i)
                mismatches = mismatches + 1;
            end
        end
    end
end
assert(mismatches == 0, ...
    'Test 3 failed: %d elements violate S(k,n,i) = B(k,n)C(k,i).', mismatches);
fprintf('Test 3 - Spreading equation (%d elems) : PASSED\n', K*Nbits*SF);

%% Test 4 - Every +1 symbol gives the user's Walsh code unchanged
nPos = 0;
for k = 1:K
    for n = find(B(k, :) == 1)
        chips = reshape(S(k, n, :), 1, SF);   % 1 x 1 x SF -> 1 x SF
        assert(isequal(chips, C(k, :)), ...
            'Test 4 failed: user %d, symbol %d (+1) does not reproduce its code.', k, n);
        nPos = nPos + 1;
    end
end
fprintf('Test 4 - Symbol +1 -> +C(k,:) (%d symbols) : PASSED\n', nPos);

%% Test 5 - Every -1 symbol gives the sign-inverted Walsh code
nNeg = 0;
for k = 1:K
    for n = find(B(k, :) == -1)
        chips = reshape(S(k, n, :), 1, SF);
        assert(isequal(chips, -C(k, :)), ...
            'Test 5 failed: user %d, symbol %d (-1) does not give -C(k,:).', k, n);
        nNeg = nNeg + 1;
    end
end
fprintf('Test 5 - Symbol -1 -> -C(k,:) (%d symbols) : PASSED\n', nNeg);

%% Test 6 - User separation: user k is spread with row k of C only
% Chip-wise product S(k,n,:) .* C(k,:) must equal B(k,n) on every chip
% (because C(k,i)^2 = 1). With any other row j ~= k it must NOT.
for k = 1:K
    for n = 1:Nbits
        chips = reshape(S(k, n, :), 1, SF);
        assert(all(chips .* C(k, :) == B(k, n)), ...
            'Test 6 failed: user %d symbol %d not spread with row %d.', k, n, k);
    end
    for j = setdiff(1:K, k)
        chips = reshape(S(k, 1, :), 1, SF);
        assert(~isequal(chips, C(j, :)) && ~isequal(chips, -C(j, :)), ...
            'Test 6 failed: user %d was spread with the code of user %d.', k, j);
    end
end
fprintf('Test 6 - Each user uses its own row of C : PASSED\n');

%% Test 7 - Invalid inputs are rejected with the right error
invalidCases = {
  % description                 B input              C input                 expected error id
  'mismatched number of users',  B(1:2, :),           C,                      'spread_cdma_symbols:userMismatch';
  'invalid BPSK value (0)',      [B(:,1:9), [0;1;1]], C,                      'spread_cdma_symbols:invalidBPSK';
  'invalid BPSK value (2)',      2 * B,               C,                      'spread_cdma_symbols:invalidBPSK';
  'invalid BPSK value (NaN)',    [NaN; 1; 1],         C,                      'spread_cdma_symbols:invalidBPSK';
  'invalid Walsh value (0)',     B,                   [C(:,1:7), [0;1;1]],    'spread_cdma_symbols:invalidWalsh';
  'invalid Walsh value (0.5)',   B,                   0.5 * C,                'spread_cdma_symbols:invalidWalsh';
  'empty BPSK input',            [],                  C,                      'spread_cdma_symbols:emptyInput';
  'empty Walsh input',           B,                   [],                     'spread_cdma_symbols:emptyInput';
  'non-numeric BPSK (char)',     'abc',               C,                      'spread_cdma_symbols:nonNumeric';
  'non-numeric Walsh (cell)',    B,                   {C},                    'spread_cdma_symbols:nonNumeric';
  'non-numeric BPSK (logical)',  B > 0,               C,                      'spread_cdma_symbols:nonNumeric';
  'SF not a power of two',       B,                   C(:, 1:6),              'spread_cdma_symbols:invalidSF';
  '3-D BPSK input',              ones(3, 4, 2),       C,                      'spread_cdma_symbols:notMatrix';
};

for t = 1:size(invalidCases, 1)
    accepted = false;
    try
        spread_cdma_symbols(invalidCases{t, 2}, invalidCases{t, 3});
        accepted = true;
    catch ME
        assert(strcmp(ME.identifier, invalidCases{t, 4}), ...
            'Test 7 failed (%s): got error "%s", expected "%s".', ...
            invalidCases{t, 1}, ME.identifier, invalidCases{t, 4});
    end
    assert(~accepted, 'Test 7 failed: %s was accepted.', invalidCases{t, 1});
end
% Wrong number of inputs (rejected by narginchk inside the function).
accepted = false;
try
    spread_cdma_symbols(B);
    accepted = true;
catch
end
assert(~accepted, 'Test 7 failed: call with one input was accepted.');
fprintf('Test 7 - %2d invalid-input cases rejected : PASSED\n', size(invalidCases, 1) + 1);

%% Test 8 (extra) - Loop result equals the vectorised formulation
% B .* reshape(C, K, 1, SF) uses implicit expansion:
% (K x Nbits x 1) .* (K x 1 x SF) -> K x Nbits x SF
S_vec = B .* reshape(C, K, 1, SF);
assert(isequal(S, S_vec), 'Test 8 failed: loop and vectorised results differ.');
fprintf('Test 8 - Loop == vectorised formulation : PASSED\n');

%% Test 9 (extra) - Chip-stream conversion used by Member 4 keeps chip order
% chipStream(k, (n-1)*SF + i) must equal S(k,n,i)
chipStream = reshape(permute(S, [1 3 2]), K, Nbits * SF);
assert(isequal(size(chipStream), [K, Nbits * SF]));
for k = 1:K
    for n = [1 2 500 Nbits]
        idx = (n - 1) * SF + (1:SF);
        assert(isequal(chipStream(k, idx), reshape(S(k, n, :), 1, SF)), ...
            'Test 9 failed: chip stream order wrong at user %d symbol %d.', k, n);
    end
end
fprintf('Test 9 - K x (Nbits*SF) chip stream order : PASSED\n');

%% Test 10 (integration) - Chips carry Member 2's original bits
% For bit 1 the block must be +C(k,:), for bit 0 it must be -C(k,:)
if hasMember2
    for k = 1:K
        expected = (2 * data(k, :)' - 1) * C(k, :);          % Nbits x SF
        assert(isequal(reshape(S(k, :, :), Nbits, SF), expected), ...
            'Test 10 failed: user %d chips do not match Member 2 bits.', k);
    end
    fprintf('Test 10 - Chips match Member 2 bits : PASSED\n');
else
    fprintf('Test 10 - SKIPPED (Member 2 folder not found)\n');
end

fprintf('\nAll tests passed.\n');

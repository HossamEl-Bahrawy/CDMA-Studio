
%% test_member2_integration.m
% Verify the interface between Member 2 and Member 3.

clc;

%% Project parameters
K = 3;
Nbits = 1000;
seed = 1;

%% Generate Member 2 outputs
[data, bpskSymbols] = generate_user_data(K, Nbits, seed);

%% Test 1: Output dimensions
assert(isequal(size(data), [K Nbits]), ...
    'Binary data dimensions are incorrect.');

assert(isequal(size(bpskSymbols), [K Nbits]), ...
    'BPSK symbols dimensions are incorrect.');

%% Test 2: Binary data values
assert(all(data(:) == 0 | data(:) == 1), ...
    'Binary data must contain only 0 and 1.');

%% Test 3: BPSK symbol values
assert(all(bpskSymbols(:) == -1 | bpskSymbols(:) == 1), ...
    'BPSK symbols must contain only -1 and +1.');

%% Test 4: BPSK mapping consistency
assert(isequal(bpskSymbols, 2*data - 1), ...
    'BPSK mapping is inconsistent with the binary data.');

%% Test 5: User row organization
for user = 1:K
    assert(isequal(bpskSymbols(user,:), ...
        2*data(user,:) - 1), ...
        sprintf('Mapping error for User %d.', user));
end

%% Display integration interface summary
fprintf('\nMember 2 Interface Verification\n');
fprintf('--------------------------------\n');
fprintf('Number of users: %d\n', K);
fprintf('Bits per user: %d\n', Nbits);
fprintf('Binary data size: %d x %d\n', size(data,1), size(data,2));
fprintf('BPSK symbols size: %d x %d\n', ...
    size(bpskSymbols,1), size(bpskSymbols,2));

fprintf('\nAll interface verification tests passed.\n');
fprintf('Outputs are ready for Member 3 to use as spreading inputs.\n');


%% test_generate_user_data.m
% Automated testing for generate_user_data
clc;
clear;

fprintf('Starting Data Generation Tests...\n\n');

%% Test 1: Default Project Configuration

K = 3;
Nbits = 1000;
seed = 1;

[data, symbols] = generate_user_data(K, Nbits, seed);

assert(isequal(size(data), [K Nbits]));
assert(isequal(size(symbols), [K Nbits]));

fprintf('Test 1 - Matrix dimensions: PASS\n');

%% Test 2: Binary Data Values

assert(all(data(:) == 0 | data(:) == 1));

fprintf('Test 2 - Binary values: PASS\n');

%% Test 3: BPSK Symbol Values

assert(all(symbols(:) == -1 | symbols(:) == 1));

fprintf('Test 3 - BPSK values: PASS\n');

%% Test 4: BPSK Mapping

assert(isequal(symbols, 2*data - 1));

fprintf('Test 4 - BPSK mapping: PASS\n');

%% Test 5: Reproducibility

[data2, symbols2] = generate_user_data(K, Nbits, seed);

assert(isequal(data, data2));
assert(isequal(symbols, symbols2));

fprintf('Test 5 - Reproducibility: PASS\n');

%% Test 6: Different Seeds

[data3, symbols3] = generate_user_data(K, Nbits, 2);

assert(~isequal(data, data3));
assert(~isequal(symbols, symbols3));

fprintf('Test 6 - Different seeds: PASS\n');

%% Test 7: Different Configuration

[data4, symbols4] = generate_user_data(5, 200, 10);

assert(isequal(size(data4), [5 200]));
assert(isequal(size(symbols4), [5 200]));

fprintf('Test 7 - Different configuration: PASS\n');

%% Test 8: Invalid K

try
    generate_user_data(0, 1000, 1);
    error('Test failed: Invalid K was accepted.');
catch ME
    assert(strcmp(ME.identifier, ...
        'generate_user_data:InvalidK'));
end

fprintf('Test 8 - Invalid K: PASS\n');

%% Test 9: Invalid Nbits

try
    generate_user_data(3, -100, 1);
    error('Test failed: Invalid Nbits was accepted.');
catch ME
    assert(strcmp(ME.identifier, ...
        'generate_user_data:InvalidNbits'));
end

fprintf('Test 9 - Invalid Nbits: PASS\n');

%% Test 10: Invalid Seed

try
    generate_user_data(3, 1000, -1);
    error('Test failed: Invalid seed was accepted.');
catch ME
    assert(strcmp(ME.identifier, ...
        'generate_user_data:InvalidSeed'));
end

fprintf('Test 10 - Invalid seed: PASS\n');

%% Final Result

fprintf('\nAll 10 tests passed successfully!\n');


clc;
clear;

fprintf('====================================\n');
fprintf(' WALSH CODE GENERATOR TESTING\n');
fprintf('====================================\n\n');

%% Test 1: Project Configuration

SF = 8;
K = 3;

[H, C, ortho] = generate_walsh_codes(SF, K);

assert(isequal(size(H), [8 8]));
assert(isequal(size(C), [3 8]));

fprintf('Test 1 - Matrix Dimensions: PASSED\n');

%% Test 2: Matrix Elements

assert(all(ismember(H(:), [-1 1])));
assert(all(ismember(C(:), [-1 1])));

fprintf('Test 2 - Matrix Elements: PASSED\n');

%% Test 3: Orthogonality

expected = SF * eye(K);

assert(isequal(ortho, expected));

fprintf('Test 3 - Orthogonality: PASSED\n');

disp('Orthogonality Matrix:');
disp(ortho);

%% Test 4: Unique Walsh Codes

assert(size(unique(C, 'rows'), 1) == K);

fprintf('Test 4 - Unique Codes: PASSED\n');

%% Test 5: Invalid Inputs

invalidCases = {
    7, 3;
    8, 0;
    8, 9;
    8, 2.5;
    -8, 3
};

for i = 1:size(invalidCases, 1)

    try
        generate_walsh_codes( ...
            invalidCases{i,1}, invalidCases{i,2});

        error('Invalid input was accepted.');

    catch ME
        if strcmp(ME.message, ...
                'Invalid input was accepted.')
            rethrow(ME);
        end
    end

end

fprintf('Test 5 - Invalid Inputs: PASSED\n');

%% Test 6: Generalization

SF_values = [2 4 8 16];

for i = 1:length(SF_values)

    currentSF = SF_values(i);
    currentK = min(3, currentSF);

    [H_test, C_test, ortho_test] = ...
        generate_walsh_codes(currentSF, currentK);

    assert(isequal(size(H_test), ...
        [currentSF currentSF]));

    assert(isequal(size(C_test), ...
        [currentK currentSF]));

    assert(isequal(ortho_test, ...
        currentSF * eye(currentK)));

    fprintf('SF = %d: PASSED\n', currentSF);

end

fprintf('\n====================================\n');
fprintf(' ALL TESTS COMPLETED SUCCESSFULLY\n');
fprintf('====================================\n');


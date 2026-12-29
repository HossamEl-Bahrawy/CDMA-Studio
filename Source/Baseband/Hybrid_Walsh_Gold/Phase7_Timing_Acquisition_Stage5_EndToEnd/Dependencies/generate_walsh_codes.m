
function [H, C, orthogonalityMatrix] = generate_walsh_codes(SF, K)
% GENERATE_WALSH_CODES
% Generates a Sylvester Hadamard matrix and selects Walsh codes.
%
% Inputs:
%   SF - Spreading Factor (positive power of 2)
%   K  - Number of users (positive integer, K <= SF)
%
% Outputs:
%   H - Complete Hadamard matrix (SF x SF)
%   C - Selected Walsh codes (K x SF)
%   orthogonalityMatrix - C * C'

%% 1. Input Validation

if nargin ~= 2
    error('Two inputs are required: SF and K.');
end

if ~isnumeric(SF) || ~isreal(SF) || ...
        ~isscalar(SF) || ~isfinite(SF) || ...
        SF < 1 || SF ~= floor(SF)
    error('SF must be a positive integer.');
end

if ~isnumeric(K) || ~isreal(K) || ...
        ~isscalar(K) || ~isfinite(K) || ...
        K < 1 || K ~= floor(K)
    error('K must be a positive integer.');
end

if mod(log2(SF), 1) ~= 0
    error('SF must be a positive power of two.');
end

if K > SF
    error('K cannot exceed SF.');
end

%% 2. Generate Hadamard Matrix Recursively

H = generate_hadamard_recursive(SF);

%% 3. Select the First K Walsh Codes

C = H(1:K, :);

%% 4. Calculate Orthogonality Matrix

orthogonalityMatrix = C * C';

end


%% Local Recursive Function

function H = generate_hadamard_recursive(N)

% Base case
if N == 1
    H = 1;
    return;
end

% Generate the smaller Hadamard matrix
H_previous = generate_hadamard_recursive(N / 2);

% Apply Sylvester construction
H = [H_previous,  H_previous;
    H_previous, -H_previous];

end



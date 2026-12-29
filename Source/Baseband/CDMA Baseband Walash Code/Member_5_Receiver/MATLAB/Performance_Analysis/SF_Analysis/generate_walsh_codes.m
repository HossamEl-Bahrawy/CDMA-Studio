function C = generate_walsh_codes(SF)
%GENERATE_WALSH_CODES Generate a Sylvester Walsh-Hadamard matrix.
% SF must be a positive power of two.
%
% The returned matrix has bipolar entries (+1/-1) and satisfies:
% C * C.' = SF * eye(SF).

validateattributes(SF, {'numeric'}, ...
    {'scalar','integer','positive','finite'});

assert(2^round(log2(SF)) == SF, ...
    'SF must be a power of two.');

H = 1;
while size(H,1) < SF
    H = [H, H; H, -H]; %#ok<AGROW>
end

C = H;

end

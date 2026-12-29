

function [C, info] = generate_msequence_user_codes()
% Three user codes formed from cyclic phases of one degree-5 m-sequence.
% This is a controlled demonstration of shifted m-sequence codes.
[mSeq, ~, mInfo] = generate_m_sequences();
base = 1 - 2*double(mSeq); % bipolar mapping: binary 0 -> +1, 1 -> -1
shifts = [0 5 12];          % cyclic chip shifts assigned to Users 1..3
C = zeros(3, mInfo.period);
for k = 1:3
    C(k,:) = circshift(base, [0 shifts(k)]);
end
info = mInfo;
info.userShifts = shifts;
info.codeLength = mInfo.period;
info.codeFamilyDescription = 'Three cyclic shifts of the first m-sequence';
end
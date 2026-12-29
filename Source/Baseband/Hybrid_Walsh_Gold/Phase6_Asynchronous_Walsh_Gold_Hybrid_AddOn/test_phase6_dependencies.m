% Quick structural test for Phase 6 dependencies and code construction.
clc; clear;
phaseFolder=fileparts(mfilename('fullpath'));
addpath(fullfile(phaseFolder,'Dependencies'));
addpath(phaseFolder);
lengths=[7 15 31];
for G=lengths
    [C,info]=generate_hybrid_walsh_gold_codes(4,G);
    assert(isequal(size(C),[3 4*G]));
    assert(max(max(abs((C*C.')/(4*G)-eye(3)))) < 1e-12);
    assert(all(ismember(C(:),[-1 1])));
    fprintf('G=%d: hybrid code construction PASS (SF=%d)\n',G,4*G);
end
fprintf('Structural dependency test passed. Full Phase 6 requires run_phase6_asynchronous.\n');

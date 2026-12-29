function check_strict(root,folder)
% Run the supplied comparator on fresh output, then challenge it with one ULP.
old=path; restore=onCleanup(@()path(old));
addpath(fullfile(root,'Source','Cellular'),'-begin');
assert(strcmpi(which('cdma_regression'),fullfile(root,'Source','Cellular','cdma_regression.m')));
ref=fullfile(root,'Source','OriginalBands','Band_Results','CDMA_Bands.mat');
dirName=fullfile(folder,'Cellular','Continuous_Results');
load(fullfile(dirName,'CDMA_Bands.mat'),'R');
status=readtable(fullfile(dirName,'regression.csv'));
assert(height(status)==9 && all(status.Identical));
v=jsondecode(fileread(fullfile(folder,'Studio.json')));
assert(v.strict && v.frames==100);
R.output=tempname;mkdir(R.output);
cleanup=onCleanup(@()discard(R.output));
checks=cdma_regression(R,ref);
assert(height(checks)==9 && all(checks.Identical));
fprintf('STRICT_PASS %s, all nine fields, %d chips\n',v.mode,sum(arrayfun(@(w)numel(w.rxChips),R.rf),'all'));
x=R.rf(2,1).rxChips(1);R.rf(2,1).rxChips(1)=x+eps(x);
caught=false;
try
    cdma_regression(R,ref);
catch ex
    caught=contains(ex.message,'Numerical differences found');
end
assert(caught,'A one-ULP change was accepted');
fprintf('NEGATIVE_CONTROL_PASS %s rejected one ULP\n',v.mode);
end
function discard(folder)
delete(fullfile(folder,'regression.csv'));rmdir(folder);
end

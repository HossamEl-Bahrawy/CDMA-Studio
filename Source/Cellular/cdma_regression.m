function checks=cdma_regression(R,originalMat)
%CDMA_REGRESSION Compare all five tables, both code matrices and RF arrays.
% Run after run_cdma_bands(100,false) with the archived CDMA_Bands.mat.
a=load(originalMat,'R');
assert(isfield(a,'R') && a.R.settings.frames==R.settings.frames);
names={'Walsh','Hybrid','rf','spectra','rfCheck','linkBudget','control','mobile','timing'};
match=false(numel(names),1); rows=zeros(numel(names),1);
for i=1:numel(names)
    name=names{i};
    rows(i)=size(R.(name),1);
    match(i)=isequaln(R.(name),a.R.(name));
    fprintf('Exact equality: %s = %d\n',name,match(i));
end
checks=table(string(names(:)),rows,match,'VariableNames',{'Field','Rows','Identical'});
writetable(checks,fullfile(R.output,'regression.csv'));
assert(all(match),'Numerical differences found. Inspect regression.csv.');
end

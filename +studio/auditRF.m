function report=auditRF(root,out)
% Secondary audit. Does not modify regression.csv or the original reference.
base=fullfile(out,'Cellular','Continuous_Results');
a=load(fullfile(root,'Source','OriginalBands','Band_Results','CDMA_Bands.mat'),'R');
b=load(fullfile(base,'CDMA_Bands.mat'),'R');
assert(a.R.settings.frames==100 && b.R.settings.frames==100);
for key=["Walsh","Hybrid","spectra","linkBudget","control","mobile","timing"]
    assert(isequaln(a.R.(key),b.R.(key)),'Strict mismatch in %s',key)
end
assert(isequaln(removevars(a.R.rfCheck,'MaxChipError'),removevars(b.R.rfCheck,'MaxChipError')));
assert(all(b.R.rfCheck.BitErrorsInFirstSymbol==0));
assert(isequaln(rmfield(a.R.rf,'rxChips'),rmfield(b.R.rf,'rxChips')));
limit=1e-12; % 1000x tighter than the original directRadio clean-chip criterion
delta=arrayfun(@(u,v)max(abs(u.rxChips-v.rxChips)),a.R.rf,b.R.rf);
peak=arrayfun(@(v)max(abs(v.rxChips-v.txChips)),b.R.rf);
assert(all(delta(:)<=limit)&&all(peak(:)<=limit),'RF recovery outside tolerance.');
assert(isequal(reshape(peak.',[],1),b.R.rfCheck.MaxChipError));
report=struct('strict',isequaln(a.R.rf,b.R.rf)&&isequaln(a.R.rfCheck,b.R.rfCheck),...
    'maxAbsDifference',max(delta(:)),'maxChipError',max(peak(:)),'limit',limit);
disp(report)
end
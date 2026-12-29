function check_reduced(dest)
% Use a fresh test installation for this additional integration run.
here=pwd; p=path; r=rng;
t=tic;
out=cdma_run('all',2);
assert(strcmp(here,pwd) && strcmp(p,path) && isequal(r,rng));
assert(isfile(fullfile(out,'Results.html')));
d=studio.catalog(here,out);
assert(nnz(endsWith(d.names,'.mat'))==80);
T=studio.read(d,'hybrid_AWGN.csv');
f=studio.read(d,'Full_Frames');
assert(all(T.Trials==2)&&height(f.F.trials)==48);
assert(~any(d.names=="regression.csv"));
app=CDMA_GUI();cl=onCleanup(@()app.close());app.testing=true;
app.select(out);
for k=[3 8 9 10 11 12]
    app.show(k);drawnow;
    assert(strlength(app.lastError)==0,'%s',app.lastError);
end
fprintf('REDUCED_PASS all 2 frames, %d trials, %d MAT files in %.2f seconds\n',height(f.F.trials),nnz(endsWith(d.names,'.mat')),toc(t));
copyfile(fullfile(out,'Run_log.txt'),fullfile(dest,'all2-controller.log'));
end

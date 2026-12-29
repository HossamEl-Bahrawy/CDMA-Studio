function baseline(modes, dest)
failed=false;
for id=string(modes)
    file=fullfile(dest,id+".log");
    diary(file);
    k=tic;
    try
        here=pwd; savedPath=path; random=rng; f=figure('Visible','off');
        out=cdma_run(char(id));
        assert(strcmp(pwd,here)&&strcmp(path,savedPath)&&isequal(random,rng)&&isgraphics(f));
        delete(f);
        assert(isfile(fullfile(out,'Results.html')));
        n=@(x) numel(dir(fullfile(out,'**',['*.' x])));
        fprintf('BASELINE PASS %s %.3fs %d MAT %d PNG %d CSV %s\n',id,toc(k),n('mat'),n('png'),n('csv'),out);
    catch ex
        failed=true;
        disp(getReport(ex,'extended','hyperlinks','off'));
        fprintf('BASELINE FAIL %s %.3fs\n',id,toc(k));
    end
    diary off
end
assert(~failed,'Failure in baseline suite');
end
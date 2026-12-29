function summary=run_all_gui_tests(reuse)
% Run from the project root with Tests/GUI on path.
% A supplied dedicated test copy reuses only the measurements generated
% by exercise_modes. Default builds an isolated test installation.
root=fileparts(fileparts(fileparts(mfilename('fullpath'))));
if nargin==0
    work=fullfile(root,'Tests','Sandbox',char(datetime('now','Format','yyMMdd_HHmmss')));
    mkdir(work);mkdir(fullfile(work,'Runs'));mkdir(fullfile(work,'Tests','Evidence'));
    for file=["+studio","Source","Reference","Reports","CDMA_Viewer.html","CDMA_GUI.m","START_GUI.m","cdma_run.m","cdma_index.m","Project guide.html","README.txt"]
        copyfile(fullfile(root,file),fullfile(work,file));
    end
    docs=dir(fullfile(root,'*.md'));for j=1:numel(docs),copyfile(fullfile(root,docs(j).name),work);end
    workers=fullfile(work,'Tests','Evidence','workers');
    exercise_modes(work,[studio.modes "regression"],workers);
else
    work=char(reuse);assert(~strcmpi(work,root)&&isfile(fullfile(work,'cdma_run.m')));
    workers=fullfile(work,'Tests','Evidence','workers');
end
ev=fullfile(root,'Tests','Evidence','suite');if ~isfolder(ev),mkdir(ev);end
exports=fullfile(work,'Exports');if ~isfolder(exports),mkdir(exports);end
results=struct('test',{},'outcome',{},'seconds',{},'detail',{});
run('Environment and backend license',@environment);
run('Source integrity',@()check_integrity(root,fullfile(ev,'post.sha256')));
run('Limits and invalid configurations',@()check_edges(work));
run('Archived signal and radio physics',@()check_physics(studio.catalog(work)));
run('Controller state and UI startup',@startup);
q=tic; a=studio.App(work);a.testing=true;
cl=onCleanup(@()shutdown(a));fprintf('Studio construction %.3f seconds\n',toc(q));
run('Navigation, dark and light',@pages);
run('38 archived and two live engineering views',@()check_views(a,''));
run('Interactive controls and document targets',@()check_controls(a));
a.select("Reference");a.show(1);
run('Four export formats and chart types',@()check_exports(a,exports));
run('Browser, comparison and error recovery',@()check_browser(a,exports));
files=dir(fullfile(workers,'*.json')); assert(numel(files)==11);
for j=1:numel(files)
    rec=jsondecode(fileread(fullfile(workers,files(j).name)));
    dirName=fullfile(work,'Runs',rec.run);v=jsondecode(fileread(fullfile(dirName,'Studio.json')));
    assert(rec.exit==0)
    run("Controller, files and GUI / "+erase(files(j).name,'.json'),@()check_mode(a,dirName,string(v.mode),v.frames));
    if strcmp(v.mode,'all'),allPath=dirName;end
    if strcmp(v.mode,'cellular')&&v.frames==100,cellPath=dirName;end
end
run('Strict original 100-frame regression',@strict);
run('Live, repeated, concurrent, cancellation and close',@()check_live(a));
if isvalid(a.fig),a.close();end
pause(1.5);
frames=dir(fullfile(work,'Runs','*_frames'));
for j=1:numel(frames)
    folder=fullfile(frames(j).folder,frames(j).name);
    v=jsondecode(fileread(fullfile(folder,'Studio.json')));
    if v.frames==1,one=studio.catalog(work,folder);end
end
run('Adapter validation and exact frame decisions',@()check_lab(studio.catalog(work),one));
run('Restart and cleanup',@restart);
run('Final original-file integrity',@()check_integrity(root,fullfile(ev,'post.sha256')));
summary=struct('version',version,'total',numel(results),'passed',nnz(string({results.outcome})=="PASS"),...
    'failed',nnz(string({results.outcome})=="FAIL"),'skipped',0,'results',results);
writelines(string(jsonencode(summary,'PrettyPrint',true)),fullfile(ev,'results.json'));
writetable(struct2table(results),fullfile(ev,'results.csv'));
report=["# CDMA Studio automated checks";"";string(summary.passed)+" passed, "+summary.failed+" failed, 0 skipped.";""];
for r=results
    report(end+1)=sprintf('- **%s** %s (%.2f s)',r.outcome,r.test,r.seconds);
    if ~isempty(r.detail),report(end+1)="    "+string(r.detail);end
end
writelines(report,fullfile(ev,'results.md'));
fprintf('TOTAL %d PASS %d FAIL %d SKIP 0\n',summary.total,summary.passed,summary.failed);
pause(2)
assert(summary.failed==0,'One or more checks failed. See Tests/Evidence/suite/results.json.');
    function run(name,fn)
        stamp=tic;out='PASS';msg='';
        try
            fn();
        catch ex
            out='FAIL';msg=ex.message;fprintf(2,'%s\n',getReport(ex,'extended','hyperlinks','off'));
        end
        elapsed=toc(stamp);
        results(end+1)=struct('test',char(name),'outcome',out,'seconds',elapsed,'detail',msg);
        fprintf('%s %s %.3f seconds\n',out,name,elapsed);
    end
    function strict()
        check_strict(work,allPath);check_strict(work,cellPath);A=studio.auditRF(work,allPath);B=studio.auditRF(work,cellPath);
        assert(A.strict&&B.strict,'The original cellular and all strict RF equality comparison failed. See RF audit and regression.csv.');
    end
    function pages()
        s=memory;fprintf('Memory at start %.1f MiB\n',s.MemUsedMATLAB/2^20);
        for theme=["Light","Dark"]
            a.setTheme(theme);
            for idx=1:14
                t0=tic;a.show(idx);drawnow;fprintf('Page %s %d %.3f s\n',theme,idx,toc(t0));
                assert(a.lastError=="",'%s',a.lastError)
            end
        end
        s=memory;fprintf('Memory after navigation %.1f MiB\n',s.MemUsedMATLAB/2^20);
    end
    function restart()
        b=studio.App(work);assert(isvalid(b.fig));b.close();pause(1);
        assert(isempty(timerfindall('Name','CDMA Studio job')));
    end
end

function environment()
assert(ispc&&~verLessThan('matlab','24.1')&&license('test','MATLAB'));
assert(isequal(xcorr([1 2]),[2 5 2])&&qfunc(0)==.5&&all(isfinite(awgn(1:4,5))));
end

function startup()
f=figure('Visible','off');cl=onCleanup(@()delete(f));
oldpath=path;where=pwd;state=rng;
t=tic;a=CDMA_GUI();drawnow;fprintf('Cold GUI launch %.4f seconds\n',toc(t));
assert(a.page==1&&isvalid(a.fig)&&a.lastError=="");
a.close();pause(.6);assert(isequal(path,oldpath)&&isequal(pwd,where)&&isequal(rng,state)&&isvalid(f));
end

function shutdown(a)
if isvalid(a.fig),a.close();end
end


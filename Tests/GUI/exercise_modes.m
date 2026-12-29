function exercise_modes(root,modes,ev)
if ~isfolder(ev),mkdir(ev);end
for name=string(modes)
    n=100; if ismember(name,["passband","frames","cellular"]),n=2;end
    if name=="regression", name="cellular"; n=100;end
    fprintf('Starting %s (%d)\n',name,n);
    j=studio.Job(root,name,n);
    while ~j.done
        pause(.6);j.poll()
    end
    fprintf('%s | %s | %.2f seconds | exit %d | %s\n',name,j.status,j.seconds,j.exitCode,j.output)
    assert(j.status=="Complete",'Check %s',j.folder);
    assert(isfile(fullfile(j.output,'Results.html')));
    [~,id]=fileparts(j.output); data=struct('run',id,'status',j.status,'seconds',j.seconds,'exit',j.exitCode);
    writelines(string(jsonencode(data)),fullfile(ev,name+n+".json"));
    copyfile(fullfile(j.folder,'console.log'),fullfile(ev,name+n+".txt"));
    delete(j);
end
end

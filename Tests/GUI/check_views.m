function check_views(a,folder)
cases={8,'radio';9,'bands';10,'sync';11,'study'};
failures=0;
for i=1:size(cases,1)
    a.show(cases{i,1});tag=cases{i,2};assert(a.lastError=="",'%s',a.lastError);
    if ~isempty(folder)
        drawnow;pause(.35);exportapp(a.fig,fullfile(folder,sprintf('probe%d.png',cases{i,1})));
    end
    for name=string(a.handles.(tag).Items)
        fprintf('Rendering %s / %s\n',tag,name)
        a.choose(tag,name);
        if strlength(a.lastError)>0, failures=failures+1;continue,end
        assert(~isempty(a.plots)&&height(a.tableData)>0);
    end
end
assert(failures==0,'Some views failed to render')
end
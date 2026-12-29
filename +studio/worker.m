function worker(token)
% Executes in a child MATLAB only. Keep original strict regression failures visible.
root=fileparts(fileparts(mfilename('fullpath')));
job=fullfile(root,'Runs','.studio',token);
p=System.Diagnostics.Process.GetCurrentProcess();
writelines(string(p.Id)+" "+string(p.StartTime.ToFileTimeUtc()),fullfile(job,'pid.txt'));
assert(strcmpi(which('cdma_run'),fullfile(root,'cdma_run.m')),'Unexpected controller path.');
v=jsondecode(fileread(fullfile(job,'request.json')));
mode=string(v.mode); [m,~,use]=studio.modes;
assert(any(m==mode));
before=dir(fullfile(root,'Runs',"*_"+mode));
if isfile(fullfile(job,'cancel')),return,end
strict=true;
try
    if ismember(mode,["all","cellular"]),out=studio.runStrict(char(mode),v.frames);elseif use(m==mode),out=cdma_run(char(mode),v.frames);else,out=cdma_run(char(mode));end
catch ex
    now=dir(fullfile(root,'Runs',"*_"+mode));
    now=now(~ismember({now.name},{before.name}));
    if ~isscalar(now),rethrow(ex),end
    out=fullfile(now.folder,now.name);
    writelines(string(out),fullfile(job,'partial.txt'));
    rethrow(ex)
end
v.description=char(mode);
if use(m==mode),v.description=sprintf('%s  /  %d frames',mode,v.frames);end
if ~strict,v.description=[v.description '  /  RF tolerance only'];end
v.strict=strict;
v.out=out;
assert(isfile(fullfile(out,'Results.html')));
writelines(string(jsonencode(rmfield(v,'out'))),fullfile(out,'Studio.json'));
writelines(string(jsonencode(v)),fullfile(job,'result.json'));
end

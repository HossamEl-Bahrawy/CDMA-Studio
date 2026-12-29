function s=preferences(root,value)
file=fullfile(root,'StudioPreferences.json'); s=studio.defaults;
if nargin>1
    writelines(string(jsonencode(value)),file);s=value;
elseif isfile(file)
    try
        p=jsondecode(fileread(file));
        assert(ismember(string(p.theme),["Dark","Light"])&&ismember(string(p.mode),studio.modes)&&...
            ismember(string(p.scale),["Log","Linear"])&&ismember(p.density,[16 32 64 128])&&...
            ismember(string(p.format),["PNG","PDF","CSV","MAT"])&&ismember(string(p.grid),["On","Off"]))
        validateattributes(p.frames,{'double'},{'scalar','integer','>=',1,'<=',100})
        for key=["theme","mode","scale","format","grid"],p.(key)=string(p.(key));end
        s=p;
    catch
        warning('Studio:preferences','Invalid StudioPreferences.json. Using defaults.')
    end
end
end

function s=read(d,name,varargin)
name=string(name);
if ~endsWith(name,[".mat",".csv"]),name=name+".mat";end
k=find(d.names==name);
assert(isscalar(k),'Missing or ambiguous %s in %s. Select a compatible run in Results Explorer.',name,d.id);
file=d.paths(k);
if endsWith(name,".csv")
    s=readtable(file,'VariableNamingRule','preserve','TextType','string');
else
    s=load(file,varargin{:});
    assert(~isempty(fieldnames(s))&&(isempty(varargin)||all(isfield(s,varargin))),'Incomplete result in %s',name)
end
end
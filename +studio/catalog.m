function d=catalog(root,folder)
if nargin==1
    folder=fullfile(root,'Reference');
    b=fullfile(root,'Source','Baseband');
    roots={folder,fullfile(b,'CDMA Baseband Walash Code'), ...
        fullfile(b,'Gold_CDMA_Submission_Candidate','Gold_CDMA','Results'),...
        fullfile(b,'Hybrid_Walsh_Gold'),...
        fullfile(b,'MSequence_CDMA_Organized_FIXED','MSequence_CDMA_Organized','Results')};
    d.id="Reference"; d.info="Archived  /  supplied studies";
else
    roots={folder};
    [~,id]=fileparts(folder); d.id=string(id);
    d.info="Historical run";
    f=fullfile(folder,'Studio.json');
    if isfile(f)
        try
            v=jsondecode(fileread(f)); d.info=string(v.description);
        catch
            d.info="Invalid run metadata";
        end
    elseif isfile(fullfile(folder,'Run_log.txt'))
        if ~contains(fileread(fullfile(folder,'Run_log.txt')),'. Results in ')
            d.info="Partial run";
        end
    end
end
if ~isfolder(folder)
    if nargin==1
        d.info="Missing Reference directory";d.folder=root;
        warning('Studio:missingReference','Reference is missing. Only surviving original baseband files can be viewed.');
        roots=roots(2:end);folder=root;
    else
        error('Missing results folder: %s',folder)
    end
end
d.folder=folder;
d.paths=strings(0,1); d.names=d.paths;
for j=1:numel(roots)
    a=dir(fullfile(roots{j},'**','*')); a=a(~[a.isdir]);
    if isempty(a),continue,end
    names=string({a.name})'; keep=endsWith(lower(names),[".mat",".csv",".fig",".png",".txt",".html",".json",".log"]);
    d.paths=[d.paths;fullfile(string({a(keep).folder})',names(keep))];
    d.names=[d.names;names(keep)];
end
[d.names,order]=sort(d.names); d.paths=d.paths(order);
end
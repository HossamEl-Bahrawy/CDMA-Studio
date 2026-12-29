function check_browser(a,folder)
a.select("Reference");a.show(12);
assert(a.lastError=="",'%s',a.lastError)
a.exportDir=folder;
a.handles.folder.ButtonPushedFcn([],[]);a.handles.index.ButtonPushedFcn([],[]);
assert(endsWith(a.lastTarget,"Project guide.html"));
for name=["ber.csv","Hybrid_TX_H3.mat","01_RF_and_spectra.png","01_RF_and_spectra.fig","Verification.txt"]
    fprintf('Preview %s\n',name);
    select(name);assert(a.lastError=="",'%s',a.lastError);
    if endsWith(name,".mat")
        choose('variable','codeInfo');assert(height(a.tableData)>1);
        choose('variable','data');assert(height(a.tableData)==1000);
    end
end
select("ber.csv");assert(height(a.tableData)==8);
assert(isempty(findall(a.fig,'Tag','copyFile')));
ids=string(a.handles.against.Items);ids=ids(endsWith(ids,'_all'));
if ~isempty(ids),choose('against',ids(end));assert(isequal(a.tableData.EstimatedBER,a.tableData.OtherEstimatedBER));end
h=findall(a.fig,'Tag','search');h.Value='ber.csv';h.ValueChangedFcn(h,[]);assert(numel(a.handles.files.Items)==1);
choose('source','Live runs');assert(a.current=="Live runs");
r=a.runs();id=r(endsWith(r,'_clean'));choose('runList',id(1));select("Results.html");select("Run_log.txt");
assert(a.lastError=="",'%s',a.lastError);a.handles.index.ButtonPushedFcn([],[]);
assert(endsWith(a.lastTarget,'Results.html'));
choose('source','Reference');assert(a.current=="Reference");
bad=tempname(folder);mkdir(bad);
writelines("bad payload",fullfile(bad,'broken.mat'));writelines("bad payload",fullfile(bad,'broken.png'));
a.select(bad);a.show(12);assert(strlength(a.lastError)>0);
select('broken.png');assert(strlength(a.lastError)>0);
assert(~any(a.data.names=="Full_Frames.mat"));
a.show(8);assert(contains(a.lastError,'No RF link records'));
a.select("Reference");a.show(8);assert(a.lastError=="");
    function select(name)
        choose('files',a.data.paths(a.data.names==name))
    end
    function choose(tag,value)
        h=a.handles.(tag);h.Value=char(value);h.ValueChangedFcn(h,[]);drawnow;
    end
end

function check_mode(a,folder,mode,n)
start=tic;a.select(folder);
fprintf('Loaded %s in %.4f s\n',a.data.id,toc(start));
d=a.data;
assert(all(ismember(["Run_log.txt","Results.html","Studio.json"],d.names)));
meta=jsondecode(fileread(fullfile(folder,'Studio.json')));
assert(string(meta.mode)==mode&&meta.frames==n);
log=fileread(fullfile(folder,'Run_log.txt'));
assert(contains(log,"Started "+mode+" using MATLAB"));
if mode=="all"||mode=="quick",assert(contains(log,"[6/6] cellular"));else,assert(contains(log,"[1/1] "+mode));end
index=fileread(fullfile(folder,'Results.html'));
href=regexp(index,'href="([^"]+)"','tokens');
for j=1:numel(href)
    assert(isfile(fullfile(folder,strrep(href{j}{1},'%20',' '))),'Broken result link %s',href{j}{1});
end
switch mode
    case "quick", pages=[3 8 9 10];count=26;
    case "walsh",pages=[3 10 11];count=11;
    case "msequence",pages=[3 10 11];count=15;
    case "gold",pages=[3 10 11];count=13;
    case "hybrid",pages=[3 10 11];count=37;
    case "clean",pages=[9 10 11];count=1;
    case "frames",pages=[9 10 11];count=1;
    case "passband",pages=[8 11];count=2;
    case "cellular",pages=[9 10 11];count=2;
    case "all",pages=[3 8 9 10 11];count=80;
end
assert(nnz(endsWith(d.names,'.mat'))==count);
if any(d.names=="Full_Frames.mat")
    F=studio.read(d,'Full_Frames');assert(height(F.F.trials)==24*n);
end
if any(d.names=="hybrid_AWGN.csv")
    T=studio.read(d,'hybrid_AWGN.csv');assert(all(T.Trials==n))
end
if ismember(mode,["cellular","all"])&&n==100,studio.auditRF(a.root,folder);end
if mode=="all",check_physics(d);check_baseline(a.root,folder);end
for i=[12 pages]
    a.show(i);drawnow;
    assert(a.lastError=="",'%s',a.lastError);
    assert(a.current=="Live runs"&&a.data.id==string(metaFromFolder(folder)));
    if i~=12,assert(~isempty(a.plots)&&height(a.tableData)>0);end
end
end
function id=metaFromFolder(folder)
[~,id]=fileparts(folder);
end
function check_exports(a,ev)
a.show(11);a.testing=true;
a.exportDir=ev;if ~isfolder(ev),mkdir(ev);end
names=["CSV","MAT","PNG","PDF"];
for fmt=names
    a.handles.export.ButtonPushedFcn([],[]);
    assert(strcmp(a.handles.menu.Visible,'on'))
    b=a.handles.("save"+fmt);b.ButtonPushedFcn(b,[]);
    file=a.lastExport;d=dir(file);
    fprintf('Export %s (%d bytes)\n',file,d.bytes);
    assert(endsWith(file,"."+lower(fmt))&&d.bytes>0);
    switch fmt
        case "CSV"
            T=readtable(file,'VariableNamingRule','preserve');
            assert(isequal(T.Properties.VariableNames,a.tableData.Properties.VariableNames));
            assert(max(abs(T{:,:}-a.tableData{:,:}),[],'all')<1e-12);
        case "MAT"
            T=load(file);assert(isequaln(T.values,a.tableData)&&T.provenance==a.source);
        case "PNG"
            I=imread(file);assert(size(I,1)>450&&size(I,2)>850 && std(double(I(:)))>5);
        case "PDF"
            fid=fopen(file,'rb');raw=char(fread(fid,Inf,'uint8')');fclose(fid);
            assert(startsWith(raw,'%PDF-')&&contains(raw,'%%EOF')&&contains(raw,'/Page'));
    end
end
a.show(4);a.export("PNG",2);
a.show(5);a.export("PNG",1);
a.show(10);a.choose('sync',"Frame structure");a.export("PDF",1);
end

function explorer(a,p)
t=a.theme;d=a.data;
g=a.grid(p,{'1x'},{300,'1x'},0,10,t.bg);
left=a.grid(g,{21,34,33,'1x',35},{'1x'},12,7,t.panel);
a.label(left,'DATA SOURCE',12,t.cyan,'bold');
ids=unique(["Reference",a.runs(),d.id],'stable');
a.drop(left,'runList',ids,d.id,@selectRun);
uieditfield(left,'text','Placeholder','Filter files and press Enter','Value',char(a.filter),...
    'Tag','search','BackgroundColor',t.field,'FontColor',t.fg,'ValueChangedFcn',@(s,~)a.tryCall(@()search(s.Value)));
keep=contains(d.names,a.filter,'IgnoreCase',true);
paths=d.paths(keep);names=d.names(keep);
if isempty(paths)
    a.label(left,'No files match this filter.',14,t.sub);
else
    if ~any(paths==a.selectedFile)
        best=find(ismember(names,["ber.csv","clean_checks.csv","Performance_Analysis_Results.mat","hybrid_AWGN.csv",...
            "Gold_Stage12_EndToEnd_Output.mat","Phase7_Stage5_EndToEnd_Results.mat","MSequence_Pilot32_EndToEnd_Output.mat"]),1);
        if isempty(best),best=1;end
        a.selectedFile=paths(best);
    end
    box=uilistbox(left,'Items',cellstr(names),'ItemsData',cellstr(paths),'Value',char(a.selectedFile),...
        'FontName','Consolas','FontSize',12,'BackgroundColor',t.field,'FontColor',t.fg,'Tag','files',...
        'ValueChangedFcn',@(s,~)a.tryCall(@()selectFile(s.Value)));
    box.Tooltip=char(a.selectedFile);a.handles.files=box;
end
row=a.grid(left,{'1x'},{'1x','1x'},0,6,t.panel);
a.button(row,'Open folder',@()a.open(d.folder),'folder');
index=fullfile(d.folder,'Results.html');if d.id=="Reference",index=fullfile(a.root,'Project guide.html');end
b=a.button(row,'Open index',@()a.open(index),'index');b.Enable=isfile(index);
right=a.grid(g,{39,33,'1x'},{'1x'},12,6,t.panel);
a.label(right,d.id+"    /    "+d.info,14,t.cyan,'bold');
if isempty(paths),a.label(right,'Clear the filter or select another run.',14,t.sub);return,end
f=a.selectedFile;[~,stem,ext]=fileparts(f);a.resultPath=char(f);
a.source=d.id+"   /   "+stem+ext;
title=a.label(right,stem+ext,14,t.fg,'bold');title.Tooltip=char(f);
body=a.grid(right,{'1x'},{'1x'},0,6,t.panel);
try
    assert(isfile(f),'Selected result no longer exists.');
    switch lower(ext)
        case ".csv"
            T=readtable(f,'VariableNamingRule','preserve','TextType','string');
            assert(width(T)>0&&height(T)>0,'File contains no records.');
            if stem=="ber"
                body.RowHeight={32,'1x','0.75x'};
                options=["No comparison","Reference",a.runs()];opts=options(1);
                for k=2:numel(options)
                    if options(k)==d.id,continue,end
                    other=compareFile(options(k));
                    if isfile(other),opts(end+1)=options(k);end %#ok<AGROW>
                end
                choice=a.option('against',opts(1));if ~ismember(choice,opts),choice=opts(1);end
                a.drop(body,'against',opts,choice,@(v)a.choose('against',v));
                x=T.EbN0dB;ix=T.PilotSymbols==128;
                Y=[T.KnownBER(ix) T.EstimatedBER(ix)]';legendNames=["Known","Estimated"];
                if choice~="No comparison"
                    B=readtable(compareFile(choice));
                    assert(isequal(T.EbN0dB,B.EbN0dB)&&isequal(T.PilotSymbols,B.PilotSymbols)&&isequal(T.Bits,B.Bits),...
                        'Different trial counts or energy grids. Select a run with the same configuration.');
                    Y(end+1,:)=B.EstimatedBER(ix)';T.OtherEstimatedBER=B.EstimatedBER;
                    legendNames(end+1)="Other estimate";a.source=a.source+" vs "+choice;
                end
                a.plotView(body,x(ix)',Y,legendNames,{t.cyan,t.purple,t.amber},'Frame BER · pilot 128','Eb/N0 (dB)','BER',"ber");
            end
            a.tableView(body,T);
        case ".mat"
            vars=whos('-file',char(f)); assert(~isempty(vars),'MAT file has no variables.');
            list=["Variable inventory" string({vars.name})];key=a.option('variable',list(1));
            if ~ismember(key,list),key=list(1);end
            body.RowHeight={34,'1x'};
            a.drop(body,'variable',list,key,@(v)a.choose('variable',v));
            if key==list(1)
                sizes=arrayfun(@(w)join(string(w.size)," × "),vars);
                T=table(string({vars.name})',string({vars.class})',sizes(:),[vars.bytes]','VariableNames',{'Variable','Class','Shape','Bytes'});
            else
                s=load(f,char(key));value=s.(key);
                a.source=a.source+"   /   "+key;
                if isstruct(value)
                    fields=fieldnames(value);sizeText=strings(size(fields));type=sizeText;sample=type;
                    for i=1:numel(fields)
                        v=value(1).(fields{i});sizeText(i)=join(string(size(v))," × ");type(i)=class(v);
                        if isnumeric(v)&&isscalar(v),sample(i)=string(v);end
                    end
                    T=table(string(fields),sizeText,type,sample,'VariableNames',{'Field','Shape','Class','Scalar'});
                elseif istable(value)
                    T=value;
                elseif (isnumeric(value)||islogical(value))&&~isempty(value)
                    M=reshape(value,size(value,1),[]);
                    if size(M,1)<size(M,2),M=M.';end
                    M=M(1:min(end,5000),1:min(size(M,2),50));
                    T=array2table(M);title.Text=stem+"   /   "+key+"   /   preview "+height(T)+" × "+width(T);
                    if height(T)>1
                        body.RowHeight={34,'1x','0.75x'};
                        a.plotView(body,1:height(T),double(real(M(:,1)))',"Column 1",{t.cyan},key+" · first column",'Sample','Real value');
                    end
                else
                    raw=evalc('disp(value)');a.logBox(body,string(raw));return
                end
            end
            a.tableView(body,T);
        case {".png",".fig"}
            png=fullfile(fileparts(f),stem+".png");
            if ext==".fig"
                if ~isfile(png)
                    fig=openfig(char(f),'new','invisible');cl=onCleanup(@()delete(fig));
                    png=[tempname '.png'];remove=onCleanup(@()delete(png));
                    exportgraphics(fig,png);
                end
                title.Text=stem+"   /   FIG preview";
            else
                title.Text=stem+"   /   original PNG";
            end
            pixels=imread(png);uiimage(body,'ImageSource',pixels,'ScaleMethod','fit');
        otherwise
            raw=string(fileread(f));
            if ext==".html",raw=regexprep(raw,'<[^>]+>',newline);end
            a.logBox(body,raw);
    end
catch ex
    delete(body.Children);body.RowHeight={'1x'};a.tableData=table;a.plots={};
    a.label(body,"Cannot preview this file. "+string(ex.message),15,t.red);
    a.lastError=string(ex.message);
end
    function path=compareFile(id)
        if id=="Reference",path=fullfile(a.root,'Reference','Cellular','ber.csv');
        else,path=fullfile(a.root,'Runs',id,'Cellular','Continuous_Results','ber.csv');end
    end
    function search(s)
        a.filter=string(s);a.redraw();
    end
    function selectRun(s)
        if s=="Reference",a.select(s);else,a.select(fullfile(a.root,'Runs',s));end
        a.redraw()
    end
    function selectFile(s)
        a.selectedFile=string(s);a.options.variable="Variable inventory";a.options.against="No comparison";a.redraw()
    end
end

classdef App < handle
    properties
        root
        fig
        prefs
        theme
        page=1
        data
        runMode
        frames
        family="Hybrid"
        h=3
        user=1
        width
        current="Reference"
        job=[]
        timer=[]
        handles=struct
        plots={}
        tableData=table()
        resultPath=''
        source=""
        htmlViewer=[]
        exportDir
        selectedFile=""
        filter=""
        options=struct
        lastError=""
        lastExport=""
        lastTarget=""
        testing=false
        changing=false
        closing=false
        cache=[]
        cacheKey=""
    end
    properties (Constant)
        groups={1,2,[3 4],[5 6 7],8,[9 10],[12 11],13}
        sections=["Overview","Simulation Control","Baseband CDMA","Signal Chain","Passband CDMA","Cellular Bands","Results Explorer","Reports & Documentation"]
        names=["Overview","Simulation Control","Baseband CDMA","Spreading Codes","Transmitter","Channel",...
            "Receiver","Passband CDMA","Cellular Bands","Synchronization","Performance Analysis",...
            "Results Explorer","Reports & Documentation"]
        families=["Walsh","M-sequence","Gold","Hybrid"]
    end
    methods
        function a=App(root)
            a.root=root; a.prefs=studio.preferences(root); a.runMode=a.prefs.mode;
            a.frames=a.prefs.frames; a.width=a.prefs.density;
            a.exportDir=fullfile(root,'Exports');
            a.data=studio.catalog(root);
            sc=get(groot,'ScreenSize'); w=min(1580,sc(3)-38);h=min(945,sc(4)-96);
            a.fig=uifigure('Name','CDMA STUDIO   |   Advanced Wireless Communication Simulator',...
                'Position',[max(1,round((sc(3)-w)/2)) max(45,round((sc(4)-h)/2)) w h],...
                'AutoResizeChildren','off','Visible','off','Tag','CDMAStudio','HandleVisibility','off');
            a.fig.CloseRequestFcn=@(~,~)a.close();
            a.fig.WindowKeyPressFcn=@(~,e)a.key(e.Key);
            a.fig.UserData=a;
            try
                a.shell(); a.fig.Visible='on'; drawnow;
            catch e
                delete(a.fig);rethrow(e)
            end
        end
        function shell(a)
            a.theme=studio.palette(a.prefs.theme);t=a.theme;
            delete(a.fig.Children);a.handles=struct;
            a.fig.Color=t.bg;
            g=a.grid(a.fig,{68,'1x',32},{211,'1x'},0,1,t.edge);
            g.Scrollable='on'; a.handles.root=g;
            top=a.grid(g,{'1x'},{44,'1x',124,145,90,75,78,54},[16 8 16 8],8,t.panel);
            top.Layout.Column=[1 2];top.Layout.Row=1;
            uiimage(top,'ImageSource',fullfile(a.root,'+studio','mark.svg'));
            brand=a.grid(top,{27,20},{'1x'},0,0,t.panel);
            a.label(brand,'CDMA STUDIO',21,t.fg,'bold');
            a.label(brand,'Advanced Wireless Communication Simulator',12,t.sub);
            a.handles.state=a.label(top,'Ready',14,t.green,'bold');
            a.drop(top,'source',["Reference","Live runs"],a.current,@(v)a.switchSource(v));
            a.drop(top,'theme',["Dark","Light"],a.prefs.theme,@(v)a.setTheme(v));
            a.button(top,'Present',@()a.demo(),'demo');
            a.button(top,'Help',@()a.show(13),'help');
            side=a.grid(g,repmat({'1x'},1,numel(a.groups)),{'1x'},[8 12 8 12],4,t.panel);
            side.Layout.Row=2;side.Layout.Column=1;
            for j=1:numel(a.groups)
                i=a.groups{j}(1);
                b=a.button(side,sprintf('%02d   %s',j,a.sections(j)),@()a.show(i),"nav"+i);
                b.HorizontalAlignment='left';b.FontSize=13;b.FontWeight='normal';
            end
            work=a.grid(g,{42,'1x'},{'1x'},[16 11 16 11],9,t.bg);
            work.Layout.Row=2;work.Layout.Column=2;
            head=a.grid(work,{'1x'},{'1x',280,105},0,8,t.bg);
            a.handles.title=a.label(head,'Overview',23,t.fg,'bold');
            a.handles.provenance=a.label(head,'',12,t.cyan,'bold');
            a.handles.provenance.HorizontalAlignment='right';
            a.button(head,'Export',@()a.toggleExport(),'export',true);
            a.handles.menu=uipanel(a.fig,'Visible','off','BorderType','none','BackgroundColor',t.edge);
            a.handles.menu.Visible='off';
            a.handles.body=a.grid(work,{'1x'},{'1x'},0,8,t.bg);
            bot=a.grid(g,{'1x'},{75,124,80,172,'1x',260},[14 0 14 0],8,t.panel);
            bot.Layout.Row=3;bot.Layout.Column=[1 2];
            a.label(bot,['R' version('-release')],12,t.sub,'bold');
            for key=["status","elapsed","module","location","progress"]
                a.handles.(key)=a.label(bot,'',12,t.sub);
            end
            a.handles.elapsed.FontName='Consolas';
            a.fig.SizeChangedFcn=@(~,~)a.resize(); a.resize();a.show(a.page);
        end
        function resize(a)
            pos=a.fig.Position;
            if isfield(a.handles,'menu'),a.handles.menu.Visible='off';end
            if pos(3)<1180,cols={211,968};else,cols={211,'1x'};end
            if pos(4)<680,rows={68,579,32};else,rows={68,'1x',32};end
            a.handles.root.ColumnWidth=cols; a.handles.root.RowHeight=rows;
        end
        function show(a,i)
            if a.changing || ~isvalid(a.fig),return,end
            a.changing=true; restore=onCleanup(@()a.unlock());
            a.page=i; t=a.theme;a.lastError="";
            section=find(cellfun(@(ids)any(ids==i),a.groups));
            ids=a.groups{section};
            for j=1:numel(a.groups)
                k=a.groups{j}(1);
                b=a.handles.("nav"+k); b.BackgroundColor=t.panel;b.FontColor=t.sub;b.FontWeight='normal';
                if j==section,b.BackgroundColor=t.active;b.FontColor=t.cyan;b.FontWeight='bold';end
            end
            a.handles.title.Text=a.sections(section);
            a.handles.module.Text=a.names(i);
            q=a.handles.provenance;
            q.Text=a.data.id; if a.data.id=="Reference",q.Text="REFERENCE   /   Archived";end
            q.Tooltip=char(a.data.id+"   •   "+a.data.info);
            a.handles.location.Text=char("Results   /   "+a.data.id); a.handles.location.Tooltip=a.data.folder;
            a.handles.source.Value=char(a.current);
            p=a.handles.body;delete(p.Children); a.plots={};a.tableData=table; a.resultPath=''; a.source=a.data.id;
            a.handles.export.Visible='off';a.handles.menu.Visible='off';delete(a.handles.menu.Children);
            if numel(ids)>1
                layout=a.grid(p,{34,'1x'},{'1x'},0,7,t.bg);
                tabs=a.grid(layout,{'1x'},[repmat({150},1,numel(ids)) {'1x'}],0,5,t.bg);
                for k=ids
                    label=a.names(k);
                    if k==3,label="Signals";elseif k==12,label="Files";elseif k==11,label="Performance";end
                    b=a.button(tabs,label,@()a.show(k),"tab"+k);
                    if i==k,b.BackgroundColor=t.active;b.FontColor=t.cyan;end
                end
                p=a.grid(layout,{'1x'},{'1x'},0,0,t.bg);
            end
            try
                switch i
                    case 1,a.overview(p);
                    case 2,a.control(p);
                    case {3,4,5,6,7},a.baseband(p);
                    case {8,9,10,11},a.engineering(p);
                    case 12,a.explorer(p);
                    case 13,a.docs(p);
                end
                a.updateExport();
            catch ex
                delete(p.Children);a.lastError=string(getReport(ex,'extended','hyperlinks','off'));
                pane=a.grid(p,{45,100,38},{'1x'},24,10,t.panel);
                a.label(pane,'View unavailable',22,t.amber,'bold');
                a.label(pane,ex.message,15,t.fg);
                a.button(pane,'Browse results',@()a.show(12),'browse');
                fprintf(2,'%s\n',a.lastError)
            end
            a.status();
        end
        function unlock(a),a.changing=false;end
        function redraw(a),a.show(a.page);end
        function g=grid(~,parent,rows,cols,padding,gap,bg)
            if isscalar(padding),padding=repmat(padding,1,4);end
            g=uigridlayout(parent,[numel(rows),numel(cols)],'RowHeight',rows,'ColumnWidth',cols,...
                'Padding',padding,'RowSpacing',gap,'ColumnSpacing',gap,'BackgroundColor',bg);
        end
        function l=label(a,p,txt,size,color,weight)
            if nargin<5,color=a.theme.fg;end
            if nargin<6,weight='normal';end
            l=uilabel(p,'Text',char(txt),'FontName','Segoe UI','FontSize',size,'FontWeight',weight,...
                'FontColor',color,'WordWrap','on','Interpreter','none');
        end
        function b=button(a,p,txt,fn,tag,primary)
            t=a.theme;
            b=uibutton(p,'Text',char(txt),'FontName','Segoe UI','FontSize',13,'FontWeight','bold',...
                'FontColor',t.fg,'BackgroundColor',t.field,'Tag',char(tag),...
                'ButtonPushedFcn',@(~,~)a.tryCall(fn),'WordWrap','on');
            if nargin>=6&&primary,b.BackgroundColor=t.primary;b.FontColor='#FFFFFF';end
            a.handles.(tag)=b;
        end
        function b=drop(a,p,tag,items,val,fn)
            t=a.theme;
            b=uidropdown(p,'Items',cellstr(string(items)),'Value',char(string(val)),'FontName','Segoe UI',...
                'FontSize',13,'FontColor',t.fg,'BackgroundColor',t.field,'Tag',char(tag),...
                'ValueChangedFcn',@(src,~)a.tryCall(@()fn(string(src.Value))));
            a.handles.(tag)=b;
        end
        function b=num(a,p,tag,val,limits,fn)
            t=a.theme;
            b=uieditfield(p,'numeric','Value',val,'Limits',limits,'FontName','Consolas','FontSize',14,...
                'FontColor',t.fg,'BackgroundColor',t.field,'Tag',char(tag),'RoundFractionalValues','on',...
                'ValueChangedFcn',@(src,~)a.tryCall(@()fn(src.Value)));
            a.handles.(tag)=b;
        end
        function q=tableView(a,p,T)
            a.tableData=T;
            t=a.theme;
            q=uitable(p,'Data',T,'ColumnName',T.Properties.VariableNames,'RowName',{},...
                'FontName','Consolas','FontSize',12,'ForegroundColor','#263449','BackgroundColor',[rgb(t.panel);rgb(t.field)],...
                'ColumnWidth',num2cell(max(106,8*cellfun(@length,T.Properties.VariableNames)+32)),'ColumnSortable',true,'Tag','values');
            if width(T)<=8 && ~any(strlength(string(T.Properties.VariableNames))>16),q.ColumnWidth='auto';end
            if height(T)>0,addStyle(q,uistyle('FontColor',t.fg),'row',1:height(T));end
            if height(T)<5 && numel(p.RowHeight)>1,p.RowHeight{end}=32+23*height(T);end
            a.handles.values=q;
        end
        function tryCall(a,fn)
            try
                fn();
            catch ex
                a.lastError=string(getReport(ex,'extended','hyperlinks','off'));
                fprintf(2,'%s\n',a.lastError)
                if a.testing,rethrow(ex),end
                if isvalid(a.fig),uialert(a.fig,ex.message,'CDMA Studio','Icon','error');end
            end
        end
        function b=busy(a),b=~isempty(a.job)&&~a.job.done;end
        function change(a,key,value)
            a.(key)=value; a.redraw();
        end
        function v=option(a,key,default)
            if ~isfield(a.options,key),a.options.(key)=default;end
            v=a.options.(key);
        end
        function choose(a,key,value)
            a.options.(key)=value;a.redraw();
        end
        function pref(a,key,val)
            a.prefs.(key)=val; studio.preferences(a.root,a.prefs);
        end
        function setTheme(a,val)
            a.pref('theme',val);a.shell();
        end
        function key(a,key)
            if strcmp(key,'escape')&&strcmp(a.handles.menu.Visible,'on'),a.handles.menu.Visible='off';return,end
            if strcmp(key,'escape')&&strcmp(a.fig.WindowState,'fullscreen'),a.demo();end
            if strcmp(key,'f11'),a.demo();end
        end
        function demo(a)
            if strcmp(a.fig.WindowState,'fullscreen')
                a.fig.WindowState='normal';a.handles.demo.Text='Present';
            else
                a.fig.WindowState='fullscreen';a.handles.demo.Text='Exit';
            end
        end
        function r=runs(a)
            entries=dir(fullfile(a.root,'Runs','*')); entries=entries([entries.isdir]);
            r=string({entries.name}); r=sort(r(~startsWith(r,'.')),'descend');
        end
        function select(a,folder)
            if string(folder)=="Reference"
                d=studio.catalog(a.root);a.current="Reference";
            else
                d=studio.catalog(a.root,char(folder));a.current="Live runs";
            end
            a.data=d; a.cache=[]; a.cacheKey=""; a.filter=""; a.selectedFile=""; a.options=struct;
        end
        function switchSource(a,v)
            if v=="Reference",a.select("Reference");a.redraw();return,end
            r=a.runs();
            if isempty(r)
                a.handles.source.Value=char(a.current);a.show(2);
            else
                a.select(fullfile(a.root,'Runs',r(1)));a.show(12);
            end
        end
        function open(a,path)
            assert(isfile(path)||isfolder(path),'File or folder is unavailable: %s',path)
            a.lastTarget=string(path);
            if a.testing,return,end
            if endsWith(lower(string(path)),".html")
                if ~isempty(a.htmlViewer)&&isvalid(a.htmlViewer),delete(a.htmlViewer);end
                [~,doc]=fileparts(path);
                a.htmlViewer=uifigure('Name',char("CDMA Studio   /   "+string(doc)),...
                    'Position',a.fig.Position,'HandleVisibility','off','Color',a.theme.bg);
                container=a.grid(a.htmlViewer,{'1x'},{'1x'},0,0,a.theme.bg);
                relative=extractAfter(string(path),strlength(a.root)+1);
                uihtml(container,'HTMLSource',fullfile(a.root,'CDMA_Viewer.html'),'Data',char(replace(relative,"\","/")));
            else
                winopen(char(path))
            end
        end
        function status(a)
            label="Ready";stage="Idle";sec=0; c=a.theme.green;
            if ~isempty(a.job)
                j=a.job;label=j.status; stage=j.stage;sec=j.seconds;
                if a.busy(),c=a.theme.cyan;
                elseif label=="Failed",c=a.theme.red;
                elseif label~="Complete",c=a.theme.amber;end
            end
            a.handles.state.Text=label;a.handles.state.FontColor=c;
            a.handles.status.Text=label;a.handles.status.FontColor=c;
            a.handles.progress.Text=extractBefore(stage+" ",min(35,strlength(stage)+1));
            a.handles.progress.Tooltip=char(stage);
            a.handles.elapsed.Text=sprintf('%02d:%02d:%02d',floor(sec/3600),mod(floor(sec/60),60),floor(mod(sec,60)));
        end
        function start(a,mode)
            assert(~a.busy(),'A simulation is already running.');
            a.job=studio.Job(a.root,mode,a.frames);a.runMode=mode;
            a.timer=timer('ExecutionMode','fixedSpacing','Period',.8,'Name','CDMA Studio job',...
                'TimerFcn',@(~,~)a.tryCall(@()a.tick()));
            start(a.timer);a.show(2);
        end
        function tick(a)
            j=a.job;j.poll();
            if j.done
                a.clearTimer();
                if any(j.status==["Complete","RF tolerance"])
                    a.select(j.output);
                    a.show(12);
                else
                    a.show(2);
                end
            else
                a.status();
                if a.page==2&&~a.changing
                    if ~isempty(j.log),a.handles.console.Value=j.log;scroll(a.handles.console,'bottom');end
                    a.handles.stage.Text=j.stage;
                end
            end
        end
        function clearTimer(a)
            if ~isempty(a.timer)&&isvalid(a.timer),stop(a.timer);delete(a.timer);end
            a.timer=[];
        end
        function close(a)
            if a.closing,return,end
            if a.busy()&&~a.testing
                answer=uiconfirm(a.fig,'Cancel the isolated simulation and close Studio? Files already written will be retained.',...
                    'Simulation running','Options',{'Cancel run and close','Keep running'},'DefaultOption',2,'CancelOption',2);
                if ~strcmp(answer,'Cancel run and close'),return,end
            end
            a.closing=true;a.clearTimer();
            if ~isempty(a.htmlViewer)&&isvalid(a.htmlViewer),delete(a.htmlViewer);end
            if ~isempty(a.job),delete(a.job);a.job=[];end
            if isvalid(a.fig),delete(a.fig);end
        end
        function toggleExport(a)
            m=a.handles.menu;
            if strcmp(m.Visible,'on'),m.Visible='off';return,end
            r=getpixelposition(a.handles.export,true);
            h=m.Position(4);
            m.Position=[r(1)+r(3)-172 r(2)-h-3 172 h];
            m.Visible='on';
        end
        function updateExport(a)
            choices=strings(0);
            if ~isempty(a.plots),choices=["PNG","PDF"];end
            if width(a.tableData)>0,choices=[choices "CSV" "MAT"];end
            if isempty(choices),return,end
            m=a.handles.menu;
            m.Position=[1 1 172 10+36*numel(choices)];
            g=a.grid(m,repmat({33},1,numel(choices)),{'1x'},5,3,a.theme.panel);
            for fmt=choices
                kind="chart";if ismember(fmt,["CSV","MAT"]),kind="table";end
                b=a.button(g,fmt+"   /   "+kind,@()a.export(fmt),"save"+fmt);
                if fmt==a.prefs.format,b.FontColor=a.theme.cyan;end
            end
            a.handles.export.Visible='on';
            a.handles.export.Tooltip='Export the selected chart or complete numerical table';
        end
    end
end
function c=rgb(hex)
c=sscanf(hex(2:end),'%2x%2x%2x')'/255;
end

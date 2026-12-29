function path=export(a,fmt,index)
a.handles.menu.Visible='off';
assert(ismember(fmt,["PNG","PDF","CSV","MAT"]));
if ~isfolder(a.exportDir),[ok,msg]=mkdir(a.exportDir);assert(ok,'%s',msg);end
stem=regexprep(char(a.names(a.page)),'[^a-zA-Z]+','_');
path=fullfile(a.exportDir,sprintf('%s_%s_%s.%s',stem,a.data.id,datetime('now','Format','yyyyMMdd_HHmmss_SSS'),lower(fmt)));
assert(~isfile(path),'An export already exists. Please retry.');
if ismember(fmt,["CSV","MAT"])
    values=a.tableData; provenance=a.source; %#ok<NASGU>
    if fmt=="MAT",save(path,'values','provenance');else,writetable(values,path);end
else
    if nargin<3
        index=1;
        if numel(a.plots)>1
            items=arrayfun(@(k)sprintf('%d   %s',k,a.plots{k}.Title.String),1:numel(a.plots),'UniformOutput',false);
            [index,ok]=listdlg('ListString',items,'SelectionMode','single','Name','Export chart','ListSize',[410 120]);
            if ~ok,path='';return,end
        end
    end
    ax=a.plots{index};
    f=figure('Visible','off','Position',[1 1 1050 570],'Color',a.theme.panel,'InvertHardcopy','off');
    cleanup=onCleanup(@()delete(f));
    dst=axes(f);copyobj(ax.Children,dst);
    for key=["Color","XColor","YColor","XScale","YScale","XLim","YLim","YDir","XGrid","YGrid","GridColor","GridAlpha","CLim"]
        dst.(key)=ax.(key);
    end
    % Preserve discrete trial identifiers and heatmap categories when copying UI axes.
    if strcmp(ax.YTickMode,'manual')
        dst.YTick=ax.YTick;
        if strcmp(ax.YTickLabelMode,'manual'),dst.YTickLabel=ax.YTickLabel;end
    end
    if strcmp(ax.XTickMode,'manual')
        dst.XTick=ax.XTick;
        if strcmp(ax.XTickLabelMode,'manual'),dst.XTickLabel=ax.XTickLabel;end
    end
    if strcmp(ax.Title.String,'Independent captures')
        dst.XAxis.Exponent=0;
        guard=findobj(dst,'Type','patch','DisplayName','Guard');
        if ~isempty(guard)
            xline(dst,mean(guard(1).XData),'Color',a.theme.purple,'LineWidth',2,'HandleVisibility','off');
            marks=gobjects(1,3);
            labels=["Pilot","Guard","Payload"];
            for k=1:3
                patches=findobj(dst,'Type','patch','DisplayName',labels(k));
                marks(k)=patches(1);
            end
            legend(dst,marks,cellstr(labels),'Location','southoutside','Orientation','horizontal','TextColor',a.theme.fg,'Box','off');
        end
    end
    dst.FontName='Segoe UI';dst.FontSize=13;colormap(dst,colormap(ax));
    title(dst,ax.Title.String,'Color',a.theme.fg,'Interpreter','none');
    subtitle(dst,char(a.source),'Color',a.theme.sub,'Interpreter','none');
    xlabel(dst,ax.XLabel.String,'Interpreter','none');ylabel(dst,ax.YLabel.String,'Interpreter','none');
    if ~isempty(ax.Legend),legend(dst,'Location','best','Box','off','Interpreter','none','TextColor',a.theme.fg);end
    if ~isempty(findobj(dst,'Type','image')),cb=colorbar(dst);cb.Color=a.theme.sub;end
    exportgraphics(dst,path,'Resolution',180,'BackgroundColor',a.theme.panel);
end
assert(isfile(path),'Export failed. Check the destination.');
a.lastExport=string(path);
if ~a.testing,uialert(a.fig,path,'Exported','Icon','success');end
end

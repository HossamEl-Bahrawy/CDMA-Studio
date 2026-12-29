function styleAxes(a,ax,heading,xUnit,yUnit,showLegend)
t=a.theme;
ax.Color=t.panel;ax.XColor=t.sub;ax.YColor=t.sub;ax.FontName='Segoe UI';ax.FontSize=12;
ax.GridColor=t.sub;ax.GridAlpha=.17;ax.MinorGridAlpha=.11;ax.Box='off';
ax.TickDir='out';ax.TickLength=[.005 .005];
grid(ax,char(lower(a.prefs.grid)));
title(ax,heading,'Interpreter','none','Color',t.fg,'FontSize',14);
xlabel(ax,xUnit,'Interpreter','none','Color',t.sub);
ylabel(ax,yUnit,'Interpreter','none','Color',t.sub);
if showLegend
    lg=legend(ax,'Location','best','Box','off','Interpreter','none','TextColor',t.fg,'FontSize',11);
    lg.AutoUpdate='off';
end
a.plots{end+1}=ax;
end
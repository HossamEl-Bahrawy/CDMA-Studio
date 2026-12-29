function large_layout(dest)
% Fixed logical canvas in a smaller visible window. Pan to all four corners.
app=CDMA_GUI();app.testing=true;cl=onCleanup(@()app.close());
app.fig.Position=[12 45 1366 768];
for theme=["Dark","Light"]
    app.prefs.theme=theme;app.shell();drawnow;
    outer=uigridlayout(app.fig,[1 1],'Scrollable','on','Padding',[0 0 0 0]);
    app.handles.root.Parent=outer;
    for size=[1920 2560;1080 1440]
        outer.RowHeight={size(2)};outer.ColumnWidth={size(1)};
        for page=[1 11]
            app.show(page);drawnow;pause(.3);
            actual=app.handles.root.Position;
            fprintf('%s %d logical canvas %s\n',theme,page,mat2str(actual));
            assert(all(abs(actual(3:4)-size')<2));
            for corner=["top","bottom"]
                if corner=="top",scroll(outer,'top','left');else,scroll(outer,'bottom','right');end
                drawnow;pause(.45);
                exportapp(app.fig,fullfile(dest,sprintf('%s_%d_%d_%s.png',theme,page,size(1),corner)));
            end
        end
    end
end
end
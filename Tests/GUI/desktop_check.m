function desktop_check(dest)
assert(usejava('desktop'),'Run in MATLAB desktop mode.');
fprintf('MATLAB desktop %s, initial screen %s, %g logical dpi\n',version,mat2str(groot().ScreenSize),groot().ScreenPixelsPerInch)
if ~isfolder(dest),mkdir(dest);end
app=START_GUI;cl=onCleanup(@()app.close());app.testing=true;
tc=matlab.uitest.TestCase.forInteractiveUse;
tc.press(app.handles.nav2);assert(app.page==2);
tc.choose(app.handles.mode,'frames');assert(app.runMode=="frames")
tc.type(app.handles.frames,3);assert(app.frames==3)
tc.press(app.handles.reset);
tc.press(app.handles.settings);assert(app.page==14);
tc.press(app.handles.help);assert(app.page==13);
tc.press(app.handles.nav1);assert(app.page==1);
tc.press(app.handles.demo);pause(.6);
assert(strcmp(app.fig.WindowState,'fullscreen'));snapshot('Presentation');
tc.press(app.handles.demo);pause(.4);
for theme=["Dark","Light"]
    if app.prefs.theme~=theme,tc.choose(app.handles.theme,char(theme));end
    assert(app.prefs.theme==theme);
    for size=[1366;768]
        app.fig.Position=[15 40 size'];pause(.4);
        tc.press(app.handles.nav1);
        snapshot(theme+"_Home_"+size(1));
        tc.press(app.handles.nav12);tc.press(app.handles.tab11);
        snapshot(theme+"_Performance_"+size(1));
    end
    app.fig.Position=[12 50 1366 768];
    for k=1:14
        section=find(cellfun(@(ids)any(ids==k),app.groups));
        tc.press(app.handles.("nav"+app.groups{section}(1)));
        if app.page~=k,tc.press(app.handles.("tab"+k));end
        assert(app.page==k);
        assert(app.lastError=="",'%s',app.lastError);
        snapshot(compose("%s_%02d",theme,k));
    end
end
tc.choose(app.handles.theme,'Dark')
app.fig.Position=[12 50 1180 680];tc.press(app.handles.nav5);tc.press(app.handles.tab6);snapshot('Minimum');
fprintf('Desktop interactions passed.\n')
    function snapshot(id)
        drawnow;pause(.45);file=fullfile(dest,string(id)+".png");exportapp(app.fig,file);
        info=imfinfo(file);fprintf('%s %d x %d\n',id,info.Width,info.Height);
        fprintf('Requested inner rectangle now %s\n',mat2str(app.fig.Position(3:4)));assert(all(abs([info.Width info.Height]-round(app.fig.Position(3:4)))<=2));
    end
end

function settings(a,p)
t=a.theme;g=a.grid(p,{'1x'},{'1x','1x'},0,12,t.bg);
left=a.grid(g,{34},{'1x'},18,7,t.panel);left.Scrollable='on';
a.label(left,'Display and defaults',20,t.fg,'bold');
a.field(left,'Theme','prefTheme',["Dark","Light"],a.prefs.theme,@(x)a.setTheme(x));
a.field(left,'Default workflow','defaultMode',studio.modes,a.prefs.mode,@(x)savePref('mode',x));
a.field(left,'Default frames per point','defaultFrames',[1 100],a.prefs.frames,@(x)savePref('frames',x));
a.field(left,'BER scale','prefScale',["Log","Linear"],a.prefs.scale,@(x)a.pref('scale',x));
a.field(left,'Chart grid','grid',["On","Off"],a.prefs.grid,@(x)a.pref('grid',x));
a.field(left,'Signal window','density',string([16 32 64 128]),a.prefs.density,@(x)savePref('density',str2double(x)));
a.field(left,'Highlight export format','prefFormat',["PNG","PDF","CSV","MAT"],a.prefs.format,@(x)a.pref('format',x));
a.hint(left,'Preferences are saved with this installation. Reset Parameters applies the saved workflow and frame count.',63);
right=a.grid(g,{34,55,38,24,79,36,36,68,36},{'1x'},18,10,t.panel);right.Scrollable='on';
a.label(right,'Storage and execution',20,t.fg,'bold');
a.label(right,'Results are saved in Runs beside the controller. Historical results stay in place.',14,t.sub);
a.button(right,'Open Runs folder',@()a.open(fullfile(a.root,'Runs')),'openRuns');
a.label(right,'EXPORT FOLDER',12,t.cyan,'bold');
a.label(right,a.exportDir,13,t.sub);
a.button(right,'Choose export folder',@chooseDir,'destination');
a.button(right,'Open export folder',@openDir,'openExports');
a.label(right,'The optional export destination applies until you close Studio. The default is the project Exports folder.',14,t.sub);
b=a.button(right,'Restore Studio defaults',@reset,'defaults');b.Enable=~a.busy();
    function savePref(key,value)
        a.pref(key,value);
        if key=="density",a.width=value;end
    end
    function chooseDir()
        folder=uigetdir(a.root,'Choose a writable export folder');
        if isequal(folder,0),return,end
        a.exportDir=folder;a.redraw();
    end
    function openDir()
        if ~isfolder(a.exportDir),mkdir(a.exportDir);end
        a.open(a.exportDir);
    end
    function reset()
        a.prefs=studio.defaults;studio.preferences(a.root,a.prefs);
        a.runMode=a.prefs.mode;a.frames=a.prefs.frames;a.width=a.prefs.density;
        a.exportDir=fullfile(a.root,'Exports');a.options=struct;a.shell()
    end
end

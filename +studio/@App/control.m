function control(a,p)
t=a.theme;[m,desc,uses]=studio.modes;idx=m==a.runMode;
g=a.grid(p,{'1x'},{316,'1x'},0,12,t.bg);
left=a.grid(g,{22,34,47,20,32,68,37,35,35,35,35},{'1x'},14,7,t.panel);left.Scrollable='on';
a.label(left,'WORKFLOW',12,t.cyan,'bold');
b=a.drop(left,'mode',m,a.runMode,@(v)a.change('runMode',v));b.Enable=~a.busy();
a.label(left,desc(idx),14,t.fg);
a.label(left,'Frames per point   /   1–100',13,t.sub);
b=a.num(left,'frames',a.frames,[1 100],@(v)a.change('frames',v));b.Enable=~a.busy()&&uses(idx);
a.label(left,'Frames affect cellular and hybrid RF sweeps only. Baseband trials stay fixed. Cellular regression runs at 100 frames.',13,t.sub);
b=a.button(left,'Run simulation',@()a.start(a.runMode),'run',true);b.Enable=~a.busy();
b=a.button(left,'Quick check',@()a.start("quick"),'quick');b.Enable=~a.busy();
b=a.button(left,'Run full project',@()a.start("all"),'full');b.Enable=~a.busy();
b=a.button(left,'Reset parameters',@reset,'reset');b.Enable=~a.busy();
b=a.button(left,'Cancel simulation',@()a.job.cancel(),'cancel');b.FontColor=t.red;b.Enable=a.busy();
right=a.grid(g,{26,42,'1x',36},{'1x'},14,8,t.panel);
a.label(right,'Execution log',19,t.fg,'bold');
stage='Ready to launch a dedicated MATLAB process.'; log="Workflow messages will appear here.";
if ~isempty(a.job)
    stage=a.job.stage; log=a.job.log;
    if a.job.status=="Failed",stage="Failed. Inspect the preserved job log.";end
end
a.handles.stage=a.label(right,stage,14,t.cyan,'bold');
a.handles.console=uitextarea(right,'Editable','off','BackgroundColor',t.bg,'FontColor',t.fg,...
    'FontName','Consolas','FontSize',13,'Value',log,'Tag','console');
row=a.grid(right,{'1x'},{'1x','1x'},0,8,t.panel);
a.button(row,'Open Runs folder',@()a.open(fullfile(a.root,'Runs')),'runsFolder');
b=a.button(row,'Job files',@()a.open(a.job.folder),'jobFolder');b.Enable=~isempty(a.job);
    function reset()
        a.runMode=a.prefs.mode;a.frames=a.prefs.frames;a.redraw();
    end
end
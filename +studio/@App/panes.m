function [controls,canvas,plots]=panes(a,p,n,hasTable)
t=a.theme;
g=a.grid(p,{'1x'},{'1x',220},0,10,t.bg);
rows={48,'1x'};
if hasTable,rows{3}='0.40x';end
canvas=a.grid(g,rows,{'1x'},[10 6 10 10],6,t.panel);
a.handles.caption=a.label(canvas,'',13,t.sub);a.handles.caption.Tag='caption';
if n==1
    plots=a.grid(canvas,{'1x'},{'1x'},0,8,t.panel);
elseif n==2
    plots=a.grid(canvas,{'1x'},{'1x','1x'},0,10,t.panel);
else
    plots=a.grid(canvas,{'1x','1x'},{'1x','1x'},0,9,t.panel);
end
controls=a.grid(g,{21},{'1x'},[12 12 12 12],6,t.panel);controls.Scrollable='on';
a.label(controls,'INSPECTOR',12,t.cyan,'bold');
end
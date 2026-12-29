function launcher_smoke(app)
root=pwd;
if nargin<1,app=START_GUI();end
cl=onCleanup(@()app.close());
assert(isvalid(app.fig)&&strcmp(app.fig.Visible,'on'));
assert(strcmpi(app.root,root)&&strcmpi(which('cdma_run'),fullfile(root,'cdma_run.m')));
assert(isfile(fullfile(root,'Reports','CDMA_Report.pdf'))&&isfile(fullfile(root,'Documentation','CDMA_presentation.html')));
assert(numel(app.data.names)>200);
assert(app.lastError=="",'%s',app.lastError);
for k=[3 8 9 10 11 12 13]
    app.show(k);drawnow
    assert(app.lastError=="",'%s',app.lastError);
end
fprintf('LAUNCH_PASS %s %s %d reference files\n',version,root,numel(app.data.paths));
pause(1);
end
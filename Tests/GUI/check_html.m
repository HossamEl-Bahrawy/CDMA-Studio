function check_html(dest,copyRoot)
a=CDMA_GUI();cl=onCleanup(@()a.close());
a.show(13);a.handles.doc3.ButtonPushedFcn([],[]);drawnow;pause(2);
assert(isvalid(a.htmlViewer)&&a.lastError=="")
exportapp(a.htmlViewer,fullfile(dest,'Guide.png'));
disp('Opened integrated project guide');
entries=dir(fullfile(copyRoot,'Runs','*_cellular'));assert(~isempty(entries));a.select(fullfile(entries(1).folder,entries(1).name));a.show(12);
a.handles.index.ButtonPushedFcn([],[]);drawnow;pause(2)
assert(isvalid(a.htmlViewer)&&a.lastError=="")
exportapp(a.htmlViewer,fullfile(dest,'Index.png'));disp('Opened actual run HTML');
a.close();assert(~isvalid(a.htmlViewer));pause(1);
end
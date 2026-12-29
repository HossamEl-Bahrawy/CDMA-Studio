function check_live(a)
a.testing=true;a.select("Reference");a.show(2);
invoke('mode','clean'); press('run'); assert(a.busy());
blocked=false;
try
    studio.Job(a.root,"quick",1);
catch ex
    disp(ex.message);blocked=contains(ex.message,'active');
end
assert(blocked,'Second controller should be blocked');
assert(strcmp(a.handles.mode.Enable,'off'));
a.show(3);assert(a.busy()&&a.page==3);a.show(2);wait();
assert(a.job.status=="Complete"&&a.job.exitCode==0&&a.page==12&&a.current=="Live runs");
first=a.job.output;
fprintf('Clean run completed %.2fs %s\n',a.job.seconds,first);
a.show(9);assert(a.lastError==""&&height(a.tableData)==10)
a.show(2);invoke('mode','frames');invoke('frames',1);press('run');wait()
assert(a.job.status=="Complete"&&~strcmp(first,a.job.output)&&isfile(fullfile(first,'Results.html')));
a.show(10);assert(a.lastError=="");d=studio.read(a.data,'Full_Frames');assert(height(d.F.trials)==24);
fprintf('Single frame completed %.2fs %s\n',a.job.seconds,a.job.output);
a.show(1);press('full');
k=tic;
while ~isfile(fullfile(a.job.folder,'pid.txt'))&&toc(k)<60,pause(.25);end
assert(a.busy());pause(1);press('cancel');wait();assert(a.job.status=="Cancelled");
fprintf('Cancelled during full run %.2fs. Worker exit %d\n',a.job.seconds,a.job.exitCode);
a.show(2);press('quick');assert(a.busy());a.close();
assert(~isvalid(a.fig)&&isempty(timerfindall('Name','CDMA Studio job')));disp('Closed during startup. No active Studio timer.');
    function invoke(tag,value)
        h=a.handles.(tag);h.Value=value;h.ValueChangedFcn(h,[]);
    end
    function press(tag)
        h=a.handles.(tag);h.ButtonPushedFcn(h,[]);
    end
    function wait()
        t=tic;
        while a.busy()&&toc(t)<180
            pause(.4);assert(a.lastError=="",'%s',a.lastError);
        end
        pause(.5);assert(~a.busy()&&a.lastError=="",'%s',a.lastError);
    end
end
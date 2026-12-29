classdef Job < handle
    properties
        process
        lock
        channel
        folder
        root
        mode
        status="Starting"
        stage="Launching MATLAB"
        started
        seconds=0
        done=false
        cancelling=false
        output=''
        log=""
        exitCode=NaN
    end
    methods
        function j=Job(root,mode,n)
            mode=string(mode); [m,~,uses]=studio.modes;
            assert(isscalar(mode)&&any(m==mode),'Unsupported workflow.');
            if uses(m==mode)
                validateattributes(n,{'double'},{'integer','scalar','>=',1,'<=',100})
            else
                n=100;
            end
            assert(ispc && isfile(fullfile(root,'cdma_run.m')) && isfile(fullfile(root,'Source','Cellular','cdma_receive.m')),'Missing Windows backend or project files.')
            assert(strlength(root)<=88,'Move the project to a shorter writable path for legacy MATLAB filenames (88 characters or fewer).')
            assert(java.io.File(root).getUsableSpace()>1e9,'Allow at least 1 GB of free space before running.');
            j.root=root; j.mode=mode; j.started=tic;
            dirName=fullfile(root,'Runs','.studio');
            if ~isfolder(dirName),[ok,msg]=mkdir(dirName);assert(ok,'%s',msg);end
            file=java.io.RandomAccessFile(fullfile(dirName,'active.lock'),'rw');
            j.channel=file.getChannel();
            try
                j.lock=j.channel.tryLock();
                assert(~isempty(j.lock))
            catch
                j.channel.close();
                error('Another Studio run is active in this installation.')
            end
            token=char(java.util.UUID.randomUUID);
            j.folder=fullfile(dirName,token);
            [ok,msg]=mkdir(j.folder);assert(ok,'%s',msg);
            v=struct('mode',mode,'frames',n);
            writelines(string(jsonencode(v)),fullfile(j.folder,'request.json'));
            si=System.Diagnostics.ProcessStartInfo();
            si.FileName=fullfile(matlabroot,'bin','matlab.exe');
            si.Arguments=sprintf('-wait -sd "%s" -logfile "%s" -batch "studio.worker(''%s'')"',root,fullfile(j.folder,'console.log'),token);
            si.WorkingDirectory=root; si.CreateNoWindow=true; si.UseShellExecute=false;
            si.WindowStyle=System.Diagnostics.ProcessWindowStyle.Hidden;
            j.process=System.Diagnostics.Process.Start(si);
        end
        function poll(j)
            if j.done,return,end
            j.seconds=toc(j.started);
            if j.cancelling,j.stopChild();end
            f=fullfile(j.folder,'console.log');
            if isfile(f)
                id=fopen(f,'rb');
                if id>=0
                    fseek(id,0,'eof'); len=ftell(id); fseek(id,max(0,len-12000),'bof');
                    txt=native2unicode(fread(id,Inf,'*uint8')','UTF-8'); fclose(id);
                    lines=splitlines(string(txt)); lines=lines(strlength(strip(lines))>0);
                    j.log=lines(max(1,end-70):end);
                    steps=regexp(txt,'(?m)^\[\d+/\d+\] \w+|^TEST \d+[^\r\n]*|^  (?:run_|test_)\w+|^Running run_\w+','match');
                    if ~isempty(steps),j.stage=strip(string(steps{end}));end
                    if ~j.cancelling,j.status="Running";end
                end
            end
            if ~j.process.HasExited,return,end
            j.exitCode=double(j.process.ExitCode); j.done=true;
            j.release();
            result=fullfile(j.folder,'result.json');
            partial=fullfile(j.folder,'partial.txt');
            j.status="Failed"; j.stage="See job log";
            if isfile(partial),j.output=char(strip(fileread(partial)));end
            if j.cancelling
                j.status="Cancelled";j.stage="Stopped";
            elseif j.exitCode==0 && isfile(result)
                v=jsondecode(fileread(result)); j.output=v.out;
                if v.strict,j.status="Complete";else,j.status="RF tolerance";end
                j.stage=string(v.description);
            end
            writelines(j.status+"  exit "+j.exitCode+"  "+j.seconds+" s",fullfile(j.folder,'exit.txt'));
        end
        function cancel(j)
            if j.done || j.process.HasExited,return,end
            j.cancelling=true; j.status="Stopping"; j.stage="Waiting for child";
            writelines("stop",fullfile(j.folder,'cancel'));
            j.stopChild();
        end
        function stopChild(j)
            f=fullfile(j.folder,'pid.txt');
            if ~isfile(f),return,end
            try
                v=split(strip(string(fileread(f))));
                child=System.Diagnostics.Process.GetProcessById(int32(str2double(v(1))));
                if child.Id~=System.Diagnostics.Process.GetCurrentProcess().Id && ...
                        string(child.StartTime.ToFileTimeUtc())==v(2) && ...
                        strcmpi(char(child.MainModule.FileName),fullfile(matlabroot,'bin','win64','MATLAB.exe'))
                    child.Kill();
                end
            catch
                % The child may already be gone or its marker still being written.
            end
        end
        function release(j)
            if ~isempty(j.lock)&&j.lock.isValid(),j.lock.release();end
            if ~isempty(j.channel)&&j.channel.isOpen(),j.channel.close();end
            if ~isempty(j.process),j.process.Dispose();end
        end
        function delete(j)
            if ~isempty(j.process)&&~j.done
                j.cancel();
                j.process.WaitForExit(30000);
            end
            j.release();
        end
    end
end
function out = runStrict(mode,nFrames)
%CDMA_RUN Run one project workflow without editing the supplied source.
%   out = cdma_run('quick')         Clean links across all six modules
%   out = cdma_run('all')           Full experiment sequence
%   out = cdma_run('cellular',100)  Full cellular-band chapter and regression
%   out = cdma_run('frames',100)    Continuous frames only
%   Also 'walsh', 'msequence', 'gold', 'hybrid', 'passband' and 'clean'.
if nargin<1, mode='quick'; end
if nargin<2, nFrames=100; end
mode=validatestring(mode,{'quick','all','walsh','msequence','gold','hybrid','passband','cellular','frames','clean'});
validateattributes(nFrames,{'numeric'},{'scalar','positive','integer','finite'});
base=fileparts(fileparts(mfilename('fullpath')));
source=fullfile(base,'Source');
assert(isfile(fullfile(source,'Cellular','cdma_receive.m')),'Keep the Source folder next to cdma_run.m.');
out=fullfile(base,'Runs',[char(datetime('now','Format','yyyyMMdd_HHmmss_SSS')) '_' mode]);
assert(~isfolder(out),'A run already exists at this time. Please retry.');
[ok,msg]=mkdir(out); assert(ok,'%s',msg);
old=rememberState();
restore=onCleanup(@() restoreState(old));
set(groot,'DefaultFigureVisible','off');
for i=1:numel(old.fig), set(old.fig(i),'HandleVisibility','off'); end
% Run only private copies. Several older scripts clear their local workspace,
% close visible plots and save relative to mfilename('fullpath').
quick=strcmp(mode,'quick');
if quick || strcmp(mode,'all')
    jobs={'walsh','msequence','gold','hybrid','passband','cellular'};
else
    jobs={mode};
end
logLine(out,'Started %s using MATLAB %s',mode,version);
logLine(out,'Each module uses fresh copies of its MATLAB files.');
for j=1:numel(jobs)
    job=jobs{j};
    try
        cd(base); path(old.paths); addpath(base); rng(1,'twister');
        logLine(out,'[%d/%d] %s',j,numel(jobs),job);
        if ismember(job,{'walsh','msequence','gold','hybrid'})
            baseband(source,out,job,quick);
        elseif strcmp(job,'passband')
            dirName=fullfile(out,'Passband');
            copyCode(fullfile(source,'Passband'),dirName);
            cd(dirName);
            ensureLocal('run_cdma_passband',dirName);
            trials=nFrames; if quick, trials=0; end
            run_cdma_passband('both',trials);
            for name={'walsh','hybrid'}
                assert(isfile(fullfile(dirName,'Passband_Results',[name{1} '_passband.mat'])));
                if ~quick, assert(isfile(fullfile(dirName,'Passband_Results',[name{1} '_AWGN.csv']))); end
            end
        else
            dirName=fullfile(out,'Cellular');
            copyCode(fullfile(source,'Cellular'),dirName);
            cd(dirName);
            ensureLocal('run_cdma_bands',dirName);
            section='full';
            if quick || strcmp(job,'clean'), section='clean'; end
            if strcmp(job,'frames'), section='frames'; end
            if strcmp(section,'full')
                file=fullfile(dirName,'run_cdma_bands.m');
                code=fileread(file);
                expr='dot(passband,lo)/dot(lo,lo)';
                assert(isscalar(strfind(code,expr)),'Unexpected RF source.');
                code=strrep(code,expr,'studio.rfDot(passband,lo)/studio.rfDot(lo,lo)');
                fid=fopen(file,'wb');assert(fid>=0);
                written=fwrite(fid,unicode2native(code,'UTF-8'),'uint8');fclose(fid);
                assert(written>0);rehash;
                logLine(out,'Fixed-order fused RF projection on private copy.');
            end
            R=run_cdma_bands(nFrames,false,section);
            assert(height(R.checks.clean)==10 && all(R.checks.clean.EstimatedErrors==0));
            if ~strcmp(section,'clean')
                assert(height(R.frames.trials)==24*nFrames);
                cdma_delay_theory(R);
            end
            if strcmp(section,'full') && nFrames==100
                ref=fullfile(source,'OriginalBands','Band_Results','CDMA_Bands.mat');
                cdma_regression(R,ref);
                logLine(out,'Exact match against the original five tables, code matrices, RF traces and spectra.');
            end
        end
        logLine(out,'Completed %s',job);
    catch problem
        logLine(out,'Stopped in %s. %s',job,getReport(problem,'extended','hyperlinks','off'));
        try
            cdma_index(out,'Partial run');
        catch indexProblem
            fprintf(2,'The partial results index could not be written. %s\n',indexProblem.message);
        end
        rethrow(problem)
    end
end
cd(base);
logLine(out,'Completed %s. Results in %s',mode,out);
cdma_index(out,mode);
fprintf('\nOpen the results index: %s\n',fullfile(out,'Results.html'));
end

function baseband(source,out,job,quick)
src=fullfile(source,'Baseband'); dest=fullfile(out,'Baseband');
wal='CDMA Baseband Walash Code';
mseq=fullfile('MSequence_CDMA_Organized_FIXED','MSequence_CDMA_Organized');
gold=fullfile('Gold_CDMA_Submission_Candidate','Gold_CDMA');
hy='Hybrid_Walsh_Gold';
switch job
    case 'walsh'
        root=fullfile(dest,wal);
        copyCode(fullfile(src,wal),root);
        m5=fullfile(root,'Member_5_Receiver','MATLAB');
        addpath(fullfile(root,'Member_4','Matlab'),m5,fullfile(m5,'Receiver'),fullfile(m5,'Performance_Analysis'));
        steps={'run_stage1_transmitter','run_stage1_member4','main'};
        if ~quick
            steps=[steps {'test_awgn_channel','run_awgn_receiver','run_ber_vs_snr',...
                'run_theoretical_vs_simulated','run_performance_analysis','run_sync_analysis',...
                'run_multiuser_validation','run_sf_analysis'}];
        end
        oldScripts(out,root,steps);
        checkZero(root,'Noiseless_Receiver_Results.mat','BER_overall');
        if ~quick, locate(root,'Performance_Analysis_Results.mat'); end
    case 'msequence'
        root=fullfile(dest,mseq);
        copyCode(fullfile(src,mseq),root);
        addpath(genpath(fullfile(root,'MATLAB')));
        steps={'run_msequence_transmitter','run_msequence_receiver'};
        if ~quick
            steps=[steps {'run_msequence_synchronization','run_independent_user_synchronization',...
                'run_independent_user_data_recovery','run_data_aided_independent_acquisition',...
                'run_separate_pilot_independent_sync','run_msequence_awgn_pilot_performance',...
                'run_msequence_pilot_length_study','run_msequence_pilot_length_statistical_validation',...
                'run_msequence_pilot32_end_to_end','run_msequence_mai_awgn_diagnostic',...
                'run_msequence_single_vs_multiuser_ber','run_msequence_user_count_study',...
                'run_msequence_residual_timing_study'}];
        end
        oldScripts(out,root,steps);
        checkZero(root,'MSequence_Receiver_Noiseless_Output.mat','overallBER');
        if ~quick, locate(root,'MSequence_Pilot32_EndToEnd_Output.mat'); end
    case 'gold'
        root=fullfile(dest,gold);
        copyCode(fullfile(src,gold),root);
        addpath(genpath(fullfile(root,'MATLAB')));
        if quick
            oldScripts(out,root,{'run_gold_code_validation','run_gold_transmitter','run_gold_receiver_noiseless'});
        else
            cd(root); ensureLocal('RUN_ALL',root);
            logLine(out,'Running the original Gold RUN_ALL in its empty Results directory.');
            RUN_ALL();
            locate(root,'Gold_Stage12_EndToEnd_Output.mat');
        end
        checkZero(root,'Gold_Receiver_Noiseless_Output.mat','BER_overall');
    case 'hybrid'
        root=fullfile(dest,hy);
        % The original setup routines locate Walsh and Gold by relative path.
        for d={wal,gold,hy}
            if ~isfolder(fullfile(dest,d{1})), copyCode(fullfile(src,d{1}),fullfile(dest,d{1})); end
        end
        steps={'test_hybrid_code_generation','test_hybrid_transmitter','test_hybrid_receiver'};
        if ~quick
            steps=[steps {'test_hybrid_awgn_mai','test_phase5_comparison','run_phase6_asynchronous',...
                'run_phase7_stage1','run_phase7_stage3_awgn','run_phase7_stage4_pilot_length',...
                'run_phase7_stage5_end_to_end'}];
        end
        oldScripts(out,root,steps);
        s=load(locate(root,'Hybrid_Receiver_Summary.mat'),'summary');
        assert(size(s.summary,1)==6 && all(s.summary(:,6)==0),'Hybrid clean receiver check failed.');
        if ~quick, locate(root,'Phase7_Stage5_EndToEnd_Results.mat'); end
end
end

function oldScripts(out,root,steps)
for k=1:numel(steps)
    logLine(out,'  %s',steps{k});
    f=locate(root,[steps{k} '.m']);
    cd(fileparts(f));
    if ismember(steps{k},{'run_multiuser_validation','run_sf_analysis','run_sync_analysis'})
        feval(steps{k});
    else
        runOne(f);
    end
end
end

function runOne(scriptFile)
% Keep script-level clear away from the launcher and the caller.
run(scriptFile);
end

function file=locate(root,name)
items=dir(fullfile(root,'**',name));
assert(isscalar(items),'Expected one %s under %s. Found %d.',name,root,numel(items));
file=fullfile(items(1).folder,items(1).name);
end

function checkZero(root,name,field)
v=load(locate(root,name),field);
assert(isscalar(v.(field)) && v.(field)==0,'Nonzero clean BER in %s',name);
end

function ensureLocal(name,d)
assert(strcmpi(which(name),fullfile(d,[name '.m'])),'Wrong path for %s. Check MATLAB Current Folder.',name);
end

function copyCode(src,dest)
files=dir(fullfile(src,'**','*.m'));
assert(~isempty(files),'Missing MATLAB files in %s',src);
% Some phases assume that their supplied empty output folders exist.
% Recreate their directory layout without importing any saved answers.
saved=dir(fullfile(src,'**','Results'));
for j=1:numel(saved)
    if saved(j).isdir
        d=fullfile(dest,saved(j).folder(numel(src)+1:end),'Results');
        if ~isfolder(d), mkdir(d); end
    end
end
for k=1:numel(files)
    destDir=fullfile(dest,files(k).folder(numel(src)+1:end));
    % These two original scripts expect Results one level above their
    % containing directory. Only the layout of the run copy changes.
    if ismember(files(k).name,{'run_msequence_receiver.m','run_msequence_synchronization.m'})
        destDir=fullfile(dest,'MATLAB');
    end
    if ~isfolder(destDir), mkdir(destDir); end
    [ok,msg]=copyfile(fullfile(files(k).folder,files(k).name),fullfile(destDir,files(k).name));
    assert(ok,'%s',msg);
end
end

function logLine(out,fmt,varargin)
line=sprintf(fmt,varargin{:});
fprintf('%s\n',line);
fp=fopen(fullfile(out,'Run_log.txt'),'at');
assert(fp~=-1,'Cannot write the run log in %s',out);
fprintf(fp,'%s   %s\n',char(datetime('now','Format','HH:mm:ss')),line);
fclose(fp);
end

function s=rememberState()
s.dir=pwd; s.paths=path; s.random=rng; s.visible=get(groot,'DefaultFigureVisible');
s.fig=findall(groot,'Type','figure');
s.handles=cell(numel(s.fig),1);
for i=1:numel(s.fig), s.handles{i}=get(s.fig(i),'HandleVisibility'); end
end

function restoreState(s)
cd(s.dir); path(s.paths); rng(s.random); set(groot,'DefaultFigureVisible',s.visible);
nowFig=findall(groot,'Type','figure');
for i=1:numel(nowFig)
    if ~any(s.fig==nowFig(i)) && isgraphics(nowFig(i)) && strcmp(nowFig(i).Visible,'off'), delete(nowFig(i)); end
end
for i=1:numel(s.fig)
    if isgraphics(s.fig(i)), set(s.fig(i),'HandleVisibility',s.handles{i}); end
end
end


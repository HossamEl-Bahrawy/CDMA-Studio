function check_controls(a)
a.select("Reference");a.show(1);
stages=[5 5 4 5 5 6 10 7 7 11];
for k=1:10
    press("step"+k);assert(a.page==stages(k));a.show(1);
end
press('nav2');[m,~,uses]=studio.modes;
for k=1:numel(m)
    pick('mode',m(k));assert(a.runMode==m(k)&&logical(a.handles.frames.Enable)==uses(k))
end
pick('frames',1);pick('frames',100);press('reset');
press('nav3');
for f=a.families
    pick('family',f);pick('user','3');pick('window','64');pick('startBit',2);
    assert(a.family==f&&a.user==3&&height(a.tableData)==3);
end
for k=1:6,pick('hybrid',"H"+k);assert(a.h==k);end
pick('hybrid','H3');pick('signalView','Aligned experiment');pick('K',2);pick('N',50);pick('seed',67);
pick('noise','Chip SNR');pick('db',-10);assert(sum(a.tableData.Errors)>0);
pick('noise','Clean');assert(sum(a.tableData.Errors)==0)
pick('family','Gold');pick('length','15');pick('offset',2);assert(contains(a.handles.caption.Text,'exploratory'));
pick('signalView','Compare aligned links');assert(width(a.tableData)==9)
a.show(4);
for f=a.families
    pick('family',f);pick('period',a.handles.period.Items{1});pick('code1','2');pick('code2','3');pick('matrix','Chips');
    assert(~isempty(a.plots))
end
a.show(5);press('toRF');pick('rf','Hybrid');pick('rfN','16');pick('radio','AWGN performance');
a.show(7);pick('signalView','Aligned experiment');pick('noise','Eb/N0');pick('db',-20);press('jump');
a.show(9);pick('band','NR n78');pick('bands','Link experiment');pick('power',2);pick('metres','1500');pick('bitRate',1500);pick('bands','Mobile BER');pick('sf','8');pick('bands','Distance and timing');pick('dp','256');
press('inspectFrames');pick('P','256');pick('energy','0');pick('frame',100);pick('user','2');pick('sync','Live pilot trial');pick('delay',24);pick('trialSeed',7);pick('trialDB',5);pick('trialP','64');pick('guard',30);
a.show(11);pick('scale','Linear');pick('study',a.handles.study.Items{12});pick('perfP','256');press('compare');assert(a.page==3);
a.show(14);pick('prefTheme','Light');pick('defaultMode','frames');pick('defaultFrames',5);
pick('prefScale','Log');pick('grid','Off');pick('density','128');pick('prefFormat','PDF');
q=studio.preferences(a.root);
assert(q.frames==5&&q.mode=="frames"&&q.grid=="Off"&&q.density==128&&q.format=="PDF");
press('openRuns');press('openExports');press('defaults');assert(a.prefs.theme=="Dark");
a.show(13);
for k=1:14
    tag="doc"+k;
    if isfield(a.handles,tag)&&isvalid(a.handles.(tag))
        press(tag);fprintf('Checked document %d\n',k);
        if a.page==12,a.show(13);end
    end
end
if isfield(a.handles,'back')&&isvalid(a.handles.back),press('back');end
press('chain');assert(a.page==1);
    function pick(tag,value)
        h=a.handles.(tag);
        if isstring(value),value=char(value);end
        h.Value=value;h.ValueChangedFcn(h,[]);check(tag)
    end
    function press(tag)
        h=a.handles.(tag);h.ButtonPushedFcn(h,[]);check(tag)
    end
    function check(tag)
        drawnow;
        assert(a.lastError=="",'%s: %s',tag,a.lastError);
    end
end
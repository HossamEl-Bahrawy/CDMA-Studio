function overview(a,p)
t=a.theme;
g=a.grid(p,{50,78,123,'1x'},{'1x'},0,10,t.bg);
intro=a.grid(g,{'1x'},{'1x',120,144},0,8,t.bg);
a.label(intro,'Follow a bit from spreading through synchronization and recovery across six CDMA modules.',14,t.sub);
b=a.button(intro,'Quick check',@()a.start("quick"),'quick',true);b.Enable=~a.busy();
b=a.button(intro,'Full simulation',@()a.start("all"),'full');b.Enable=~a.busy();
cards=a.grid(g,{'1x'},repmat({'1x'},1,4),0,10,t.bg);
r=a.runs();last="No live runs";
if ~isempty(r)
    f=fullfile(a.root,'Runs',r(1),'Run_log.txt');
    last="Incomplete";
    if isfile(f)&&contains(fileread(f),'. Results in '),last="Complete";end
    if isfile(fullfile(fileparts(f),'Studio.json'))&&contains(fileread(fullfile(fileparts(f),'Studio.json')),'RF tolerance'),last="RF tolerance";end
end
ready="Ready";if ~isfile(fullfile(a.root,'Source','Cellular','cdma_receive.m')),ready="Missing source";end
if a.busy(),last="In progress";ready="Running";end
titles=["MODULES","CODE FAMILIES","SIMULATOR","LATEST RUN"];
nums=["06","04",ready,last];colors={t.cyan,t.purple,t.green,t.amber};
for k=1:4
    card=a.grid(cards,{17,'1x'},{'1x'},[15 10 12 8],1,t.panel);
    a.label(card,titles(k),12,t.sub,'bold');
    a.label(card,nums(k),22,colors{k},'bold');
end
diagram=a.grid(g,{20,'1x','1x'},repmat({'1x'},1,5),[12 8 12 10],5,t.panel);
b=a.label(diagram,'SIGNAL CHAIN     /     Select a stage to explore',12,t.sub,'bold'); b.Layout.Column=[1 5];
stages=["Input data","BPSK modulation","Code generation","Spreading","Combine users",...
    "Channel","Synchronization","Despreading","Data recovery","Performance"];
pages=[5 5 4 5 5 6 10 7 7 11];
for k=1:10
    b=a.button(diagram,sprintf('%02d   %s',k,stages(k)),@()a.show(pages(k)),"step"+k);
    b.FontSize=12;b.FontColor=t.cyan;
end
bottom=a.grid(g,{'1x'},{'2x','1x'},0,10,t.bg);
chart=a.grid(bottom,{'1x'},{'1x'},8,0,t.panel);
if any(a.data.names=="Performance_Analysis_Results.mat")
    v=studio.read(a.data,'Performance_Analysis_Results');
    a.plotView(chart,v.EbN0_dB,[v.BER_overall;v.BER_theory],["Walsh","BPSK theory"],{t.amber,t.fg},...
        'Aligned Walsh   /   300,000 bits per point','Eb/N0 (dB)','Bit error rate',"ber");
elseif any(a.data.names=="Full_Frames.mat")
    v=studio.read(a.data,'Full_Frames');T=v.F.ber;
    a.plotView(chart,T.EbN0dB(1:4)',reshape(T.EstimatedBER,4,[])',["P128","P256"],{t.cyan,t.purple},'Acquired frames','Eb/N0 (dB)','BER',"ber");
elseif any(a.data.names=="clean_checks.csv")
    T=studio.read(a.data,'clean_checks.csv');
    a.plotView(chart,1:height(T),[T.TrueLag T.EstimatedLag]',["Actual","Estimated"],{t.cyan,t.green},'Clean receiver validation','Check','Lag (chips)');
else
    a.label(chart,'Explore the selected run in the signal and performance views.',15,t.sub);
    a.button(chart,'Open results',@()a.show(12),'browse');
end
history=a.grid(bottom,{22,'1x',34},{'1x'},12,7,t.panel);
a.label(history,'RECENT RUNS',12,t.sub,'bold');
if isempty(r)
    a.label(history,'No runs yet. The supplied reference studies are available now.',14,t.sub);
else
    uilistbox(history,'Items',cellstr(r(1:min(12,end))),'FontName','Consolas','FontSize',12,'FontColor',t.fg,'BackgroundColor',t.field,...
        'Tag','recent','ValueChangedFcn',@(s,~)a.tryCall(@()openHistory(s.Value)));
end
a.button(history,'Results Explorer',@()a.show(12),'explore');
    function openHistory(name)
        a.select(fullfile(a.root,'Runs',name));a.show(12)
    end
end
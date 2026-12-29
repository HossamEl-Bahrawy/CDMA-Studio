function docs(a,p)
t=a.theme;
g=a.grid(p,{'1x'},{278,'1x'},0,10,t.bg);
items=["Integrated report (PDF)","Interactive project guide","Studio user guide"];
files=["Reports/CDMA_Report.pdf","Project guide.html","GUI_README.md"];
left=a.grid(g,{20},{'1x'},12,6,t.panel);left.Scrollable='on';
a.label(left,'PROJECT LIBRARY',12,t.cyan,'bold');
for j=1:numel(files)
    path=fullfile(a.root,files(j));if ~isfile(path)&&~isfolder(path),continue,end
    left.RowHeight=[left.RowHeight {34}];
    b=a.button(left,items(j),@()follow(files(j)),"doc"+j);b.HorizontalAlignment='left';b.Tooltip=char(path);
end
right=a.grid(g,{36,'1x',36},{'1x'},16,10,t.panel);
selected=a.option('document',"");
if selected==""
    a.label(right,'Using the simulator',21,t.fg,'bold');
    info=["GET STARTED";"";"Use Reference to inspect the supplied studies. In Simulation Control, choose a workflow and run it. A separate MATLAB process writes a fresh results folder. The log displays actual stages.";"";
        "TRANSMITTER AND CHANNEL";"";"BPSK maps data to ±1. Each symbol multiplies a bipolar chip sequence. The channel adds the user signals. The live aligned lab lets you change noise, code assignment and payload settings independently of the report runs.";"";
        "TIMING AND RECOVERY";"";"A pilot search identifies each user's delay. The receiver correlates the payload with its code and thresholds the soft decision at zero. In Cellular Bands > Synchronization, inspect trial 14 at −10 dB with the 128-symbol pilot in the reference run. Select user 2 to see the missed delay.";"";
        "COMPARISON AND EXPORT";"";"Use Results Explorer > Performance to compare like-for-like measurements. The four-family lab uses the same payload and energy convention. Choose Export for PNG, PDF, CSV or MAT. Press F11 for presentation mode and Esc to exit."];
    a.logBox(right,join(info,newline));
    a.button(right,'Open signal chain',@()a.show(1),'chain');
else
    a.label(right,selected,17,t.cyan,'bold');
    a.logBox(right,string(fileread(fullfile(a.root,selected))));
    a.button(right,'Back to help',@()a.choose('document',""),'back');
end
    function follow(rel)
        if rel=="Reference",a.select("Reference");a.show(12);
        elseif endsWith(rel,[".txt",".md"]),a.choose('document',rel);
        else,a.open(fullfile(a.root,rel));end
    end
end

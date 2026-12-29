function plot_study()
% Rebuild the README figures from the packaged MATLAB trials and CSVs.
base=fileparts(mfilename('fullpath'));
here=pwd; reset=onCleanup(@()cd(here)); cd(base);
dest=fullfile(base,'Documentation');
sky=[0.02 .78 .89]; amber=[1 .68 .27]; dim=[.66 .75 .83];
load('Reference/Cellular/Full_Frames.mat','F');
fig=setup(1050,445); finish=onCleanup(@()close(fig));
banner(fig,'Where did the receiver find user 2?','FRAME 14     /     E_b/N_0 = -10 dB     /     TRUE DELAY = 7 CHIPS');
for k=1:2
 p=128*k; e=studio.replay(F,p,14,-10); x=e.format.grid; y=abs(e.scores(2,:)); [best,i]=max(y); lag=x(i);
 a=axes(fig,'Position',[.073+(k-1)*.49 .185 .397 .495]); tone(a);
 c=sky; if lag~=7,c=amber;end
 plot(a,x,y,'-o','Color',c,'LineWidth',1.6,'MarkerSize',4,'MarkerFaceColor',c);
 xline(a,7,':','Color',dim,'LineWidth',1.4);
 plot(a,lag,best,'o','MarkerSize',10,'MarkerFaceColor',c,'MarkerEdgeColor','w');
 text(a,lag+1,best,['peak at ' num2str(lag)],'Color',c,'FontSize',12,'FontWeight','bold');
 title(a,sprintf('%d pilot symbols',p),'Color','white','FontSize',15);
 xlim(a,[0 max(x)]);xticks(a,0:4:max(x));xlabel(a,'Delay (chips)');ylim(a,[0 1.06]);if k==1,ylabel(a,'Absolute correlation');end
 fprintf('pilot %d, lag %d, peak %.3f\n',p,lag,best)
end
saveplot(fig,dest,'pilot-search');
clf(fig);banner(fig,'Bit errors fell as the link got cleaner','HYBRID WALSH-GOLD     /     128 PILOT SYMBOLS     /     300,000 BITS PER POINT');
b=readtable('Reference/Cellular/ber.csv');b=b(b.PilotSymbols==128,:);
a=axes(fig,'Position',[.105 .18 .81 .565]);tone(a);x=b.EbN0dB;y=b.EstimatedBER;
plot(a,x,y,'-o','Color',sky,'LineWidth',2.7,'MarkerFaceColor',sky,'MarkerSize',8);
set(a,'YScale','log');ylim(a,[.003 .85]);xlim(a,[-11 6.6]);xticks(a,x);yticks(a,[.005 .01 .03 .1 .3]);yticklabels(a,{'0.005','0.01','0.03','0.10','0.30'});
for k=1:4,text(a,x(k),y(k)*1.55,sprintf('%.5f',y(k)),'Color','white','FontWeight','bold','FontSize',12,'HorizontalAlignment','center');end
xlabel(a,'E_b/N_0 (dB)');ylabel(a,'Bit error rate');saveplot(fig,dest,'ber');
clf(fig);banner(fig,'The higher carrier had 5.57 dB lower E_b/N_0','MODELLED LINK BUDGET     /     SAME TRANSMIT POWER AND DISTANCES');
t=readtable('Reference/Cellular/linkBudget.csv');a=axes(fig,'Position',[.105 .18 .78 .56]);tone(a);
for j=1:2
 q=t((1:7)+(j-1)*7,:);c=sky;if j==2,c=amber;end
 plot(a,q.DistanceM,q.EbN0dB,'-o','LineWidth',2.4,'Color',c,'MarkerFaceColor',c,'MarkerSize',7);
 text(a,2290,q.EbN0dB(end),sprintf('%.2f dB',q.EbN0dB(end)),'Color',c,'FontWeight','bold','FontSize',11);
end
xlim(a,[700 2490]);ylim(a,[-19 10]);xticks(a,750:250:2250);xlabel(a,'Distance (m)');ylabel(a,'E_b/N_0 (dB)');
legend(a,{'1842.50 MHz','3500.01 MHz'},'Location','northeast','TextColor','w','Color','none','Box','off');
saveplot(fig,dest,'carriers');
end
function f=setup(w,h)
f=figure('Visible','off','Units','pixels','Position',[60 60 w h],'Color',[.039 .086 .15],'InvertHardcopy','off');
end
function tone(a)
hold(a,'on');grid(a,'on');set(a,'Color','none','FontName','Arial','FontSize',11,'XColor',[.77 .84 .91],'YColor',[.77 .84 .91],'GridColor',[.52 .68 .83],'GridAlpha',.25,'TickDir','out','Box','off');
end
function banner(f,h,s)
annotation(f,'textbox',[.043 .827 .94 .14],'String',h,'FontSize',20,'FontWeight','bold','Color','white','EdgeColor','none','VerticalAlignment','middle');
annotation(f,'textbox',[.043 .757 .94 .095],'String',s,'FontSize',10,'FontWeight','bold','Color',[.36 .79 .86],'EdgeColor','none','VerticalAlignment','middle');
end
function saveplot(f,d,n)
set(f,'PaperPositionMode','auto');print(f,fullfile(d,[n '.png']),'-dpng','-r170');
end

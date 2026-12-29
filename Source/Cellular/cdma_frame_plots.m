function cdma_frame_plots(F,out,showPlots)
%CDMA_FRAME_PLOTS All traces come from the saved simulation and its tables.
e=F.example; f=e.format; A=f.A; G=f.G;
blue=[0.03 .30 .57]; orange=[.77 .27 .04]; ink=[.08 .17 .28]; green=[0 .41 .37];
[fig,t]=canvas('One transmitted frame and the received transition',3,1,showPlots);
ax=panel(t,1);
assert(all(e.tx(1,A+(1:G))==0));
segments={1:A,A+(1:G),A+G+1:f.F}; colors=[blue;ink;orange];
for k=1:3
    ii=segments{k};
    stairs(ax,[ii ii(end)+1]/1000,[abs(e.tx(1,ii)) abs(e.tx(1,ii(end)))],...
        'Color',colors(k,:),'LineWidth',2);
end
xline(ax,A/1000,':','Color',ink,'LineWidth',1.1);
xlim(ax,[0 f.F/1000]); ylim(ax,[-.15 1.45]); yticks(ax,[0 1]);
title(ax,sprintf('User 1   |   %s pilot chips, %d silent chips, %d data chips',num2str(A),G,f.Q));
xlabel(ax,'Chip index (thousands)'); ylabel(ax,'Magnitude');
text(ax,A/2000,1.23,'Pilot','HorizontalAlignment','center','Color',blue,'FontWeight','bold');
text(ax,(A+f.F)/2000,1.23,'Payload','HorizontalAlignment','center','Color',orange,'FontWeight','bold');
x=-22:G+23; ix=x+A;
ax=panel(t,2);
stairs(ax,x,e.tx(1,ix),'Color',blue,'LineWidth',1.65);
xline(ax,1,'--','Color',ink); xline(ax,G+1,'--','Color',ink);
text(ax,(G+1)/2,.65,sprintf('%d zero chips',G),'HorizontalAlignment','center','FontWeight','bold');
title(ax,'User 1   |   Last pilot chip at 0, first data chip at 25');
ylim(ax,[-1.5 1.5]); yticks(ax,-1:1); xlim(ax,x([1 end])); ylabel(ax,'Amplitude');
ax=panel(t,3);
stairs(ax,x,e.clean(ix),'Color',green,'LineWidth',1.7);
last=max(e.trueLag); first=G+1+min(e.trueLag);
xline(ax,last+1,'--','Color',ink); xline(ax,first,'--','Color',ink);
text(ax,(last+1+first)/2,1.7,sprintf('%d zeros',first-last-1),'HorizontalAlignment','center','FontWeight','bold');
title(ax,sprintf('Three users before noise   |   Delays %s chips',mat2str(e.trueLag)));
ylim(ax,[-3.6 3.6]); yticks(ax,-3:3:3); xlim(ax,x([1 end])); ylabel(ax,'Sum');
xlabel(ax,'Chip offset from the last pilot chip of user 1');
finish(fig,out,'04_Frame_and_guard',showPlots);

[fig,t]=canvas(sprintf('Pilot acquisition   |   P = %d, frame %d, E_b/N_0 = %g dB',f.P,e.frame,e.db),2,2,showPlots);
for k=1:f.K
    ax=panel(t,k); score=abs(e.scores(k,:));
    plot(ax,f.grid,score,'-','Color',blue,'LineWidth',1.65);
    xline(ax,e.trueLag(k),'--','Color',green,'LineWidth',1.4);
    plot(ax,e.hat(k),max(score),'o','MarkerFaceColor',orange,'Color',orange,'MarkerSize',7);
    xlim(ax,[-.65 max(f.grid)+.65]); xticks(ax,0:4:24);
    ylim(ax,[0 1.15*max(abs(e.scores(:)))]);
    title(ax,sprintf('User %d   |   True lag %d, peak %d',k,e.trueLag(k),e.hat(k)));
    xlabel(ax,'Trial delay (chips)'); ylabel(ax,'Absolute correlation');
end
ax=panel(t,4);
a=bar(ax,[e.trueLag(:) e.hat(:)],.82,'EdgeColor','none');
a(1).FaceColor=green; a(2).FaceColor=orange;
xticks(ax,1:3); xticklabels(ax,{'User 1','User 2','User 3'});
ylim(ax,[0 max(f.grid)+1]); ylabel(ax,'Delay (chips)');
title(ax,'Delays in the same received frame');
legend(ax,{'True','Estimated'},'Location','northwest','Box','off');
finish(fig,out,'05_Pilot_correlations',showPlots);

[fig,t]=canvas('Acquisition and data recovery in real AWGN',2,2,showPlots);
B=F.ber; V=F.acquisition; x=F.parameters.testDB;
colors=[blue;orange]; marks={'o-','x--'};
ax=panel(t,1); ap=panel(t,2);
for j=1:2
    P=F.parameters.pilots(j); ii=V.PilotSymbols==P; jj=B.PilotSymbols==P;
    plot(ax,x,100*V.AllSuccess(ii),marks{j},'LineWidth',1.7,'Color',colors(j,:),'MarkerSize',8);
    plot(ap,x,100*B.TimingPenalty(jj),marks{j},'LineWidth',1.7,'Color',colors(j,:),'MarkerSize',8);
    ab=panel(t,2+j);
    g=linspace(min(x),max(x),101);
    set(ab,'YScale','log');
    plot(ab,g,.5*erfc(sqrt(10.^(g/10))),'-','Color',ink,'LineWidth',1.35);
    plot(ab,x,B.KnownBER(jj),'o','Color',blue,'MarkerSize',9,'LineWidth',1.7);
    plot(ab,x,B.EstimatedBER(jj),'x','Color',orange,'MarkerSize',8,'LineWidth',1.7);
    title(ab,sprintf('P = %d   |   Payload BER',P)); ylabel(ab,'Bit error rate');
    xlabel(ab,'Per-user E_b/N_0 (dB)'); xlim(ab,[min(x)-.7 max(x)+.7]); xticks(ab,x);
    legend(ab,{'Isolated BPSK','Perfect timing','Estimated timing'},'Location','southwest','Box','off','FontSize',10);
end
title(ax,'All three delays correct'); title(ap,'Estimated BER minus perfect BER');
lo=max(0,min(96,min(100*V.AllSuccess)-1)); ylim(ax,[lo 100.5]);
ylabel(ax,'Frames acquired (%)'); ylabel(ap,'Percentage points');
pad=max(.01,10*max(abs(B.TimingPenalty)));
ylim(ap,[min(0,min(100*B.TimingPenalty))-pad max(0,max(100*B.TimingPenalty))+pad]);
for a=[ax ap]
    xlabel(a,'Per-user E_b/N_0 (dB)'); xlim(a,[min(x)-.7 max(x)+.7]); xticks(a,x);
end
legend(ax,{'128 symbols','256 symbols'},'Location','southeast','Box','off','FontSize',10);
legend(ap,{'128 symbols','256 symbols'},'Location','northeast','Box','off','FontSize',10);
finish(fig,out,'06_Acquisition_and_BER',showPlots);
end

function [fig,t]=canvas(name,n,m,show)
vis='off'; if show, vis='on'; end
fig=figure('Visible',vis,'Color','w','Name',name,'NumberTitle','off','Units','pixels',...
    'Position',[50 40 1060 638],'InvertHardcopy','off');
t=tiledlayout(fig,n,m,'TileSpacing','compact','Padding','compact');
title(t,name,'FontName','Arial','FontSize',17,'FontWeight','bold','Color',[.075 .16 .25]);
end

function a=panel(t,k)
a=nexttile(t,k); hold(a,'on'); box(a,'on'); grid(a,'on');
set(a,'FontName','Arial','FontSize',12,'TitleFontSizeMultiplier',1.05,'LineWidth',.7,...
    'TickDir','in','Color','w','XColor',[.12 .18 .25],'YColor',[.12 .18 .25],'GridAlpha',.14);
end

function finish(fig,out,name,show)
drawnow;
exportgraphics(fig,fullfile(out,[name '.png']),'Resolution',180,'BackgroundColor','white');
savefig(fig,fullfile(out,[name '.fig']));
if ~show, close(fig); end
end

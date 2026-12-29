function ax=plotView(a,p,x,Y,names,colors,heading,xUnit,yUnit,kind)
% Each row of Y is a series. A zero BER is not a positive observation.
if nargin<10,kind="line";end
t=a.theme; names=string(names); n=numel(names);
assert(size(Y,1)==n && size(Y,2)==numel(x),'Plot shape mismatch in %s',heading)
ax=a.axesBox(p);hold(ax,'on');
useLog=kind=="ber" && a.prefs.scale=="Log" && any(Y>0,'all');
if useLog
    ax.YScale='log';
    if any(Y==0,'all'),heading=string(heading)+"   ·   zeros omitted";end
end
for j=1:n
    y=Y(j,:); if useLog,y(y==0)=NaN;end
    c=colors{1+mod(j-1,numel(colors))};
    if kind=="steps"
        h=stairs(ax,x,y,'Color',c);
    else
        h=plot(ax,x,y,'Color',c);
        if numel(x)<=32,h.Marker='o';h.MarkerSize=5;end
    end
    h.LineWidth=1.65;h.DisplayName=char(names(j));
    if contains(lower(names(j)),["theory","threshold","known","perfect","actual"])
        h.LineStyle='--';
    end
end
if numel(x)>1 && max(x)>min(x),xlim(ax,[min(x) max(x)]);end
a.styleAxes(ax,heading,xUnit,yUnit,n>1);
end
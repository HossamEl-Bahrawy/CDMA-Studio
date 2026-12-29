function ax=axesBox(a,p)
box=uipanel(p,'BorderType','none','BackgroundColor',a.theme.panel,'AutoResizeChildren','off');
ax=uiaxes(box,'Units','normalized','OuterPosition',[0 0 1 1]);
end
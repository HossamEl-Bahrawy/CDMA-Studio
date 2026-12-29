function b=logBox(a,p,raw)
t=a.theme; b=uitextarea(p,'Value',splitlines(string(raw)),'FontName','Consolas','FontSize',13,...
    'FontColor',t.fg,'BackgroundColor',t.bg,'Editable','off');
end
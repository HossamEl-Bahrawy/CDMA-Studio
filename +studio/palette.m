function t=palette(theme)
t.bg='#080F1E'; t.panel='#111C30';t.field='#18283F';t.edge='#263449';
t.fg='#F1F5F9';t.sub='#94A3B8';t.primary='#0891B2';t.active='#124359';
t.cyan='#22D3EE';t.purple='#A78BFA';t.amber='#FBBF24';t.green='#34D399';t.red='#F87171';
if theme=="Light"
    t.bg='#EFF4FA';t.panel='#FFFFFF';t.field='#E9F1F8';t.edge='#C6D4E3';
    t.fg='#101E32';t.sub='#425875';t.active='#CCEDF5';t.primary='#067990';
    t.cyan='#006E87';t.purple='#7146BD';t.amber='#985900';t.green='#077757';t.red='#B93040';
end
t.family={t.amber,t.green,t.purple,t.cyan};
end
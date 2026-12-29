function h=field(a,p,caption,key,items,val,fn)
p.RowHeight=[p.RowHeight {17,31}];
a.label(p,caption,12,a.theme.sub,'bold');
if isnumeric(items)
    h=a.num(p,key,val,items,fn);
else
    h=a.drop(p,key,items,val,fn);
end
end
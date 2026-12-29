function check_lab(d,one)
rngBefore=rng;
for family=["Walsh","M-sequence","Gold","Hybrid"]
    orig=studio.chain(d,family,3);[K,L]=size(orig.C);
    n=min(1000,size(orig.bits,2));
    % For the archived fixed links, use their exact selected rows.
    s=studio.experiment(orig.C,K,n,orig.seed,"Clean",0);
    assert(isequal(s.bits,orig.bits(:,1:n))&&isequal(s.stream,orig.stream(:,1:L*n)));
    assert(isequal(s.hard,orig.hard(:,1:n))&&s.ber==0)
    y=studio.experiment(orig.C,K,n,orig.seed,"Chip SNR",-2);
    assert(abs(y.variance-y.power*10^.2)<1e-12);
    z=studio.experiment(orig.C,K,n,orig.seed,"Eb/N0",-4);
    assert(abs(z.variance-L/2*10^.4)<1e-12 && z.ber==nnz(z.bits~=z.hard)/(K*n))
    fprintf('Lab matched %s %d symbols with archived rows\n',family,n)
end
for h=1:6
    src=studio.read(d,"Hybrid_TX_H"+h);C=studio.codes("Hybrid",h);assert(isequal(src.hybridCodes,C))
end
for L=[7 15 31]
    [~,B]=studio.codes("M-sequence",L);assert(isequal(B*B',(L+1)*eye(L)-1))
    [~,B]=studio.codes("Gold",L);
    assert(isequal(size(B),[L L])&&all(abs(B(:))==1));
end
q=studio.read(d,'Full_Frames');F=q.F;ex=F.example;
e=studio.replay(F,128,ex.frame,-10);
fprintf('Largest absolute pilot score difference %.5g\n',max(abs(e.scores-ex.scores),[],'all'));
assert(isequal(e.received,ex.received)&&isequal(e.hat,ex.hat)&&isequal(e.estimated,ex.estimated)&&isequal(e.perfect,ex.perfect));
assert(max(abs(e.scores-ex.scores),[],'all')<1e-12);studio.replay(F,256,100,5);
e=studio.trial(128,24,[0 7 15],-10,12806,1000);
q=studio.read(one,'Full_Frames');ex=q.F.example;
assert(isequal(e.received,ex.received)&&isequal(e.hat,ex.hat)&&isequal(e.estimated,ex.estimated));
assert(isequal(rngBefore,rng),'Random state changed.');
end
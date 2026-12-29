function check_edges(root)
C=studio.codes("Hybrid",6);
s=studio.experiment(C,1,1,0,"Clean",-30);assert(s.ber==0)
s=studio.experiment(C,3,10000,2^32-1,"Eb/N0",40);assert(s.ber==0);
studio.trial(4,24,[0 0 0],-30,0,1);
studio.trial(256,128,[0 24 15],40,2^32-1,10000);
for x={-1,0,[],NaN,Inf,1.4,101}
    mustFail(@()studio.Job(root,"frames",x{1}));
end
mustFail(@()studio.Job(root,"invalid",1))
mustFail(@()studio.Job(tempname,"quick",1))
mustFail(@()studio.experiment(C,0,10,1,"Clean",0))
mustFail(@()studio.experiment(C,4,10,1,"Clean",0))
mustFail(@()studio.experiment(C,2,0,1,"Clean",0))
mustFail(@()studio.experiment(C,2,1,-1,"Clean",0))
mustFail(@()studio.experiment(C,2,1,1,"invalid",0))
mustFail(@()studio.trial(5,24,[0 7 15],5,1,1))
mustFail(@()studio.trial(128,23,[0 7 15],5,1,1))
mustFail(@()studio.trial(128,24,[0 25 15],5,1,1))
mustFail(@()studio.catalog(root,tempname))
mustFail(@()studio.read(studio.catalog(root),'MissingData'))
end
function mustFail(f)
caught=false;
try,f();catch,caught=true;end
assert(caught,'Expected input rejection.');
end
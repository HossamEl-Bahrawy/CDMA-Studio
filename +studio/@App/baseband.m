function baseband(a,p)
t=a.theme; pg=a.page;
tx=["Member3_Transmitter_Output","MSequence_Transmitter_Output","Gold_Transmitter_Output","Hybrid_TX_H3"];
present=ismember(tx+".mat",a.data.names);
[side,canvas,plots]=a.panes(p,2,true);
if pg==4
    codePage();return
end
views=["Saved clean link","Aligned experiment"];
if ~any(present),views=views(2);end
if pg==3,views=[views "Compare aligned links"];end
default=views(1);
if pg==6,default="Aligned experiment";end
view=a.option("signal"+pg,default);
if ~ismember(view,views),view=default;end
a.field(side,'Data', 'signalView',views,view,@(v)a.choose("signal"+pg,v));
saved=view=="Saved clean link";compare=view=="Compare aligned links";
families=a.families;
if saved,families=families(present);end
if ~ismember(a.family,families),a.family=families(1);end
if ~compare
    a.field(side,'Code family','family',families,a.family,@(v)a.change('family',v));
    if a.family=="Hybrid"
        a.field(side,'Hybrid configuration','hybrid',"H"+(1:6),"H"+a.h,@(v)a.change('h',str2double(extractAfter(v,1))));
    end
end
fam=a.family; idx=find(a.families==fam); c=t.family{idx}; conf=[8 31 31 a.h]; L=conf(idx);
if ~saved
    K=a.option('K',3); N=a.option('N',1000); seed=a.option('seed',1);
    a.source="Live lab   /   aligned   /   "+K+" users   /   "+N+" bits   /   seed "+seed;
    a.handles.provenance.Text='LIVE LAB   /   Aligned experiment';
    if ~compare && fam~="Hybrid"
        lengths=["7","15","31"]; if fam=="Walsh",lengths=["4","8"];end
        if fam=="M-sequence",lengths="31";end
        key="length"+idx;
        L=a.option(key,L);
        if numel(lengths)>1,a.field(side,'Spreading factor','length',lengths,L,@(v)a.choose(key,str2double(v)));end
        offset=min(a.option('offset',0),L-1);
        a.field(side,'First row or shift (0-based)','offset',[0 L-1],offset,@(v)a.choose('offset',v));
    else
        offset=0;
    end
    a.field(side,'Active users','K',[1 3],K,@(v)a.choose('K',v));
    a.field(side,'Bits per user','N',[1 10000],N,@(v)a.choose('N',v));
    if compare
        a.field(side,'Random seed','seed',[0 2^32-1],seed,@(v)a.choose('seed',v));
        aligned();return
    end
    kind=a.option('noise',"Eb/N0");level=a.option('db',0);
    a.field(side,'Channel','noise',["Clean","Eb/N0","Chip SNR"],kind,@(v)a.choose('noise',v));
    if kind~="Clean",a.field(side,kind+" (dB)",'db',[-30 40],level,@(v)a.choose('db',v));end
    a.field(side,'Random seed','seed',[0 2^32-1],seed,@(v)a.choose('seed',v));
    [C,~,note]=studio.codes(fam,L,offset);
    s=studio.experiment(C,K,N,seed,kind,level);
    a.source=a.source+"   /   "+fam+" SF "+size(C,2)+"   /   "+kind;
    if kind~="Clean",a.source=a.source+" "+level+" dB";end
    a.handles.provenance.Tooltip=char(a.source);
else
    key=a.data.id+fam+a.h;
    if key~=a.cacheKey
        a.cache=studio.chain(a.data,fam,a.h); a.cacheKey=key;
    end
    s=a.cache; [K,N]=size(s.bits);
    s.noise=s.rx-s.clean;s.noisePower=mean(s.noise.^2);s.variance=0;s.power=mean(s.clean.^2);
    note="Saved transmitter and receiver · seed "+s.seed;
end
a.user=min(a.user,K);u=a.user;L=size(s.C,2);
if K>1,a.field(side,'User','user',string(1:K),u,@(v)a.change('user',str2double(v)));end
a.field(side,'Samples per window','window',string([16 32 64 128]),a.width,@(v)a.change('width',str2double(v)));
maxStart=max(1,N-a.width+1); start=min(a.option('start',1),maxStart);
if maxStart>1,a.field(side,'Start bit','startBit',[1 maxStart],start,@(v)a.choose('start',v));end
ii=start:min(N,start+a.width-1); jj=(start-1)*L+(1:min(a.width,numel(ii)*L));
err=sum(s.bits~=s.hard,2); ber=sum(err)/numel(s.bits);
a.handles.caption.Text=sprintf('%s    /    SF %d    /    %d users    /    %d bits each    /    %d errors    /    BER %.6g',fam,L,K,N,sum(err),ber);
if (fam=="Hybrid"&&ismember(a.h,[2 5]))||(fam=="Gold"&&L==15)
    a.handles.caption.Text=[a.handles.caption.Text '   ·   Gold 15 exploratory'];
end
a.hint(side,note,65);
q=canvas;
switch pg
    case 3
        a.plotView(plots,jj,[s.stream(u,jj);s.clean(jj)],["User "+u,"Composite"],{c,t.sub},'Spreading','Chip','Amplitude',"steps");
        a.plotView(plots,ii,[s.soft(u,ii);s.bpsk(u,ii)],["Despread","Actual BPSK"],{t.green,t.purple},'Recovery','Bit','Decision statistic',"steps");
        a.tableView(q,table((1:K)',sum(s.C,2),min(s.soft.*s.bpsk,[],2),err,err/N,...
            'VariableNames',{'User','ChipBalance','MinMargin','Errors','BER'}));
    case 5
        a.plotView(plots,ii,[s.bits(u,ii);s.bpsk(u,ii)],["Data","BPSK"],{t.cyan,t.purple},'Modulation','Bit','Value',"steps");
        a.plotView(plots,jj,[s.stream(u,jj);s.clean(jj)],["Spread","Sum"],{t.cyan,t.amber},'Multiuser combination','Chip','Amplitude',"steps");
        a.tableView(q,table(jj',s.C(u,1+mod(jj-1,L))',s.stream(u,jj)',s.clean(jj)',...
            'VariableNames',{'Chip','UserCode','Spread','Composite'}));
        side.RowHeight=[side.RowHeight {34}];a.button(side,'Passband modulation',@()a.show(8),'toRF');
    case 6
        a.plotView(plots,jj,[s.clean(jj);s.rx(jj)],["Transmitted","Received"],{t.cyan,t.purple},'Channel output','Chip','Amplitude');
        a.plotView(plots,jj,[s.noise(jj);s.clean(jj)-s.stream(u,jj)],["Noise","Other users"],{t.red,t.amber},'Interference at user '+string(u),'Chip','Amplitude');
        a.tableView(q,table(s.power,s.variance,s.noisePower,10*log10(s.power/s.noisePower),10*log10(L/(2*s.variance)),ber,...
            'VariableNames',{'SignalPower','NoiseVariance','NoisePower','MeasuredSNRdB','TargetEbN0dB','BER'}));
    case 7
        errors=find(s.hard(u,:)~=s.bits(u,:));
        a.plotView(plots,ii,[s.soft(u,ii);zeros(1,numel(ii))],["Correlator","Threshold"],{t.purple,t.red},'Decision statistic','Bit','Amplitude');
        a.plotView(plots,ii,[s.bits(u,ii);s.hard(u,ii)],["Actual","Recovered"],{t.cyan,t.green},'BPSK detection','Bit','Value',"steps");
        a.tableView(q,table(ii',s.bpsk(u,ii)',s.soft(u,ii)',2*s.hard(u,ii)'-1,s.bits(u,ii)',s.hard(u,ii)',...
            s.bits(u,ii)'~=s.hard(u,ii)','VariableNames',{'Bit','Symbol','Soft','Decision','Input','Output','Error'}));
        if isempty(errors)
            a.handles.caption.Text=[a.handles.caption.Text '   /   User recovered'];a.handles.caption.FontColor=t.green;
        else
            a.handles.caption.Text=sprintf('User %d    /    %d errors    /    BER %.5g    /    Overall BER %.5g    /    First error at bit %d',u,err(u),err(u)/N,ber,errors(1));
            a.handles.caption.FontColor=t.red;
            side.RowHeight=[side.RowHeight {34}];a.button(side,'Jump to first error',@()a.choose('start',errors(1)),'jump');
        end
end
    function aligned()
        levels=-5:2:9; Y=zeros(4,numel(levels)); counts=Y;
        sf=[8 31 31 3]; lengths=[8 31 31 124];
        for k=1:4
            code=studio.codes(a.families(k),sf(k));
            for j=1:numel(levels)
                z=studio.experiment(code,K,N,seed,"Eb/N0",levels(j));Y(k,j)=z.ber;counts(k,j)=sum(z.errors);
            end
        end
        names=a.families+" "+lengths;
        a.handles.caption.Text='Aligned real AWGN   /   equal energy per bit   /   identical payload and seed   /   different chip rates';
        a.hint(side,'Aligned comparison uses H3 and fixed code lengths. Each system has the same payload length and per-bit energy ratio.',112);
        a.plotView(plots,levels,Y,names,t.family,'Four systems','Eb/N0 (dB)','BER',"ber");
        a.plotView(plots,levels,counts,names,t.family,'Error counts','Eb/N0 (dB)','Errors');
        a.tableView(canvas,array2table([levels' Y' counts'],'VariableNames',{'EbN0dB','Walsh','Msequence','Gold','Hybrid','ErrW','ErrM','ErrG','ErrH'}));
    end
    function codePage()
        fam=a.family;
        a.handles.provenance.Text='LIVE LAB   /   Code generation';a.source="Generated   /   "+fam;
        a.field(side,'Family','family',a.families,fam,@(v)a.change('family',v));
        vals={["4","8","16","32"],["7","15","31"],["7","15","31"],string(1:6)};
        ix=find(a.families==fam); choices=vals{ix}; defaults=[8 31 31 3];key="period"+ix;
        n=a.option(key,defaults(ix));caption='Length';if ix==4,caption='Configuration H1–H6';end
        a.field(side,caption,'period',choices,n,@(v)a.choose(key,str2double(v)));
        [~,bank,note]=studio.codes(fam,n);[M,L]=size(bank);
        u=min(a.option('code1',1),M);v=min(a.option('code2',2),M);
        a.field(side,'Row A','code1',string(1:M),u,@(x)a.choose('code1',str2double(x)));
        a.field(side,'Row B','code2',string(1:M),v,@(x)a.choose('code2',str2double(x)));
        view=a.option('matrix',"Correlation");
        a.field(side,'Matrix','matrix',["Correlation","Chips"],view,@(x)a.choose('matrix',x));
        G=bank*bank'/L;lags=0:L-1;
        corr=@(i)arrayfun(@(d)bank(u,:)*circshift(bank(i,:),d)'/L,lags);
        ac=corr(u);cc=corr(v);
        a.plotView(plots,lags,[ac;cc],["Auto A","A × B"],{t.cyan,t.purple},'Periodic correlation','Lag (chips)','Normalized');
        ax=a.axesBox(plots);
        if view=="Correlation"
            imagesc(ax,G,[-1 1]);a.styleAxes(ax,'Zero-lag correlation','Row','Row',false);
        else
            imagesc(ax,bank,[-1 1]);a.styleAxes(ax,'Bipolar matrix','Chip','Row',false);
        end
        colormap(ax,interp1([0 .5 1],[.50 .30 .86;.10 .16 .26;.10 .82 .90],linspace(0,1,256)));
        cb=colorbar(ax);cb.Color=t.sub;grid(ax,'off');
        a.handles.caption.Text=sprintf('%s   /   %d chips   /   %s',fam,L,note);
        a.hint(side,sprintf('Row A balance  %+d\nZero-lag A × B  %.4f\nMax off-diagonal  %.4f',sum(bank(u,:)),G(u,v),max(abs(G-eye(M)),[],'all')),81);
        if isequal(G,eye(M)),msg='Orthogonal at zero lag';else,msg='Nonorthogonal family';end
        a.hint(side,msg,38);
        a.tableView(canvas,table(lags',bank(u,:)',bank(v,:)',ac',cc','VariableNames',{'ChipOrLag','A','B','AutoA','CrossAB'}));
    end
end
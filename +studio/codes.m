function [C,bank,note]=codes(family,L,offset)
% Configurable lab. Offsets rotate the selected rows or phase assignments.
if nargin<3,offset=0;end
switch string(family)
    case "Walsh"
        bank=generate_walsh_codes(L,3);
        C=bank(1+mod((0:2)+offset,L),:);
        note="Sylvester ordering  /  "+L+" rows";
    case "Hybrid"
        w=[4 4 4 8 8 8]; g=[7 15 31 7 15 31];
        [C,info]=generate_hybrid_walsh_gold_codes(w(L),g(L));
        bank=C;
        note="H"+L+"   /   Walsh "+w(L)+" × Gold "+g(L)+"   /   3 assigned rows";
        if info.goldLength15IsExploratory,note=note+"   /   exploratory";end
    otherwise
        [a,b]=generate_m_sequences_for_sf(log2(L+1));
        shifts=[0 5 12]; if L==7,shifts=[0 1 3];elseif L==15,shifts=[0 2 6];end
        bank=zeros(L,L);
        for k=1:L
            if family=="Gold"
                [~,bank(k,:)]=generate_gold_code(a,b,k-1);
            else
                bank(k,:)=circshift(1-2*a,k-1);
            end
        end
        C=bank(1+mod(shifts+offset,L),:);
        note=L+" cyclic phases";
        if family=="Gold"
            note=L+" XOR words + 2 parents";
            if L==15,note=note+"   /   exploratory, preferred-pair check FAILED";end
        end
end
end
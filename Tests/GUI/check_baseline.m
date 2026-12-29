function check_baseline(root,out)
% Regression against the named historical experiments, never filename-only matches.
pairs={
 'Performance_Analysis_Results','BER_overall BER_per_user totalBitErrors BER_theory'
 'MSequence_Pilot32_EndToEnd_Output','payloadBER acqSuccess totalBits totalBitErrors timingRMSE'
 'Gold_Stage12_EndToEnd_Output','berAcquiredOverall berPerfectOverall acqSuccessAll bitsAcquired errorsAcquired'
 'Phase7_Stage5_EndToEnd_Results','perfectBER estimatedBER estimatedErrorCount conditionalErrorCount allUserAcqSuccess'};
for i=1:size(pairs,1)
    name=[pairs{i,1} '.mat'];
    a=load(locate(fullfile(root,'Source','Baseband'),name));
    b=load(locate(out,name));
    for k=split(string(pairs{i,2}))'
        assert(isequaln(a.(k),b.(k)),'Regression in %s / %s',name,k)
        fprintf('Exact %s / %s\n',name,k)
    end
end
for f=dir(fullfile(root,'Reference','**','*.csv'))'
    a=readtable(fullfile(f.folder,f.name),'TextType','string');
    b=readtable(locate(out,f.name),'TextType','string');
    assert(isequal(size(a),size(b))&&isequal(a.Properties.VariableNames,b.Properties.VariableNames));
    for j=1:width(a)
        x=a{:,j}; y=b{:,j};
        if isequaln(x,y),continue,end
        key=a.Properties.VariableNames{j};
        if strcmp(f.name,'regression.csv') && strcmp(key,'Identical')
            error('Strict regression status differs from reference.')
        else
            assert(isnumeric(x)&&~any(contains(key,{'Errors','Bits','Frames','Seed','Correct','Lag'})));
            delta=max(abs(x-y),[],'all','omitnan');
            assert(isequal(isnan(x),isnan(y))&&all(abs(x-y)<=1e-12+2e-14*abs(x)|isnan(x),'all'),'CSV difference %s %s',f.name,key)
            fprintf('Floating difference %s / %s %.4g\n',f.name,key,delta);
        end
    end
    fprintf('Compared %s, %d rows\n',f.name,height(b));
end
end

function pathName=locate(base,name)
f=dir(fullfile(base,'**',name));
f=f(~contains({f.folder},{'Historical_Results','_Candidate\Results','MSequence_CDMA\Results'}));
assert(isscalar(f),'Ambiguous or missing %s',name);
pathName=fullfile(f.folder,name);
end

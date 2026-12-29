function file=cdma_index(out,mode)
%CDMA_INDEX Link to actual outputs only, using relocatable relative URLs.
file=fullfile(out,'Results.html');
id=fopen(file,'w','n','UTF-8');
assert(id~=-1,'Cannot write %s',file);
safe=onCleanup(@() fclose(id));
fprintf(id,'%s\n',['<!doctype html><html lang="en"><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">' ...
    '<title>CDMA results</title><style>body{max-width:1060px;margin:auto;padding:3rem 5%;color:#172e46;background:#f3f6fa;font:16px/1.48 Segoe UI,Arial,sans-serif}' ...
    'h1{font-size:2.25rem;line-height:1.2}h2{margin-top:2rem}a{color:#07569b}section{display:grid;grid-template-columns:repeat(auto-fit,minmax(min(430px,100%),1fr));gap:1rem}' ...
    'figure,details{background:white;border:1px solid #d4dfeb;padding:1rem;margin:0;border-radius:10px}img{width:100%;display:block;margin-bottom:.7rem}' ...
    'summary{cursor:pointer;font-weight:600}li,figcaption{overflow-wrap:anywhere}small{color:#26736d;font-weight:600;letter-spacing:.12em}</style>' ...
    '<small>MOBILE COMMUNICATION &nbsp; / &nbsp; CDMA</small><h1>Simulation results &middot; ' mode '</h1>' ...
    '<p><a href="Run_log.txt">Run log</a> &nbsp; &middot; &nbsp; <a href="../../Reports/CDMA_Report.pdf">Integrated report</a></p>']);
if strcmp(mode,'quick') || strcmp(mode,'clean')
    fprintf(id,'%s\n','<p>This check covers noiseless recovery. Choose the full experiment for noisy BER curves and pilot statistics.</p>');
end
for component={'Baseband','Passband','Cellular'}
    pathName=fullfile(out,component{1});
    if ~isfolder(pathName), continue; end
    files=dir(fullfile(pathName,'**','*')); files=files(~[files.isdir]);
    fprintf(id,'<h2>%s</h2><section>',component{1});
    links='';
    for k=1:numel(files)
        [~,stem,ext]=fileparts(files(k).name);
        if ~ismember(lower(ext),{'.mat','.csv','.fig','.png'}), continue; end
        f=fullfile(files(k).folder,files(k).name);
        url=strrep(f(numel(out)+2:end),'\','/'); url=strrep(url,' ','%20');
        if strcmpi(ext,'.png')
            fprintf(id,'<figure><a href="%s"><img loading="lazy" alt="%s" src="%s"></a><figcaption>%s</figcaption></figure>',...
                url,stem,url,strrep(stem,'_',' '));
        else
            links=[links '<li><a href="' url '">' files(k).name '</a></li>']; %#ok<AGROW>
        end
    end
    fprintf(id,'</section><details open><summary>Data and editable figures</summary><ul>%s</ul></details>',links);
end
fprintf(id,'</html>');
end

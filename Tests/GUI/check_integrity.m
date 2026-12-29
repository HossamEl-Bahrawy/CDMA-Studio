function check_integrity(root,dest)
a=readlines(fullfile(root,'Tests','Evidence','baseline.sha256'));
b=readlines(fullfile(root,'Reference','Source_SHA256.txt'));
a=a(strlength(a)>0); b=b(strlength(b)>0);
assert(numel(b)==184 && all(ismember(lower(b),lower(a))));
output=strings(size(a));
for i=1:numel(a)
    rel=extractAfter(a(i),66);
    file=fullfile(root,rel);
    bytes=java.nio.file.Files.readAllBytes(java.io.File(char(file)).toPath());
    md=java.security.MessageDigest.getInstance('SHA-256');
    if ~isempty(bytes),md.update(bytes);end
    digest=lower(reshape(dec2hex(typecast(md.digest(),'uint8'),2).',1,[]));
    output(i)=string(digest)+"  "+rel;
end
privateFiles=dir(fullfile(root,'+studio','private','*.m'));
assert(numel(privateFiles)==14,'Expected 14 isolated project primitives.');
for j=1:numel(privateFiles)
    f=privateFiles(j);
    candidates=b(endsWith(b,"/"+string(f.name)));
    copy=java.nio.file.Files.readAllBytes(java.io.File(fullfile(f.folder,f.name)).toPath());
    md=java.security.MessageDigest.getInstance('SHA-256');md.update(copy);
    hash=lower(reshape(dec2hex(typecast(md.digest(),'uint8'),2).',1,[]));
    assert(any(startsWith(lower(candidates),hash)),'Private copy changed: %s',f.name);
end
fprintf('All %d isolated functions match original SHA-256 records\n',numel(privateFiles));
writelines(output,dest);
assert(isequal(a,output),'Original project data changed. Inspect manifests.');
fprintf('Verified all %d original files including %d recorded MATLAB digests\n',numel(a),numel(b));
end

function f = cdma_format(C,W,P,N,G,grid)
%CDMA_FORMAT Receiver knowledge. Deliberately excludes the channel delays.
validateattributes(C,{'double'},{'real','finite','nonempty','2d'});
validateattributes(P,{'double'},{'positive','integer','scalar'});
validateattributes(N,{'double'},{'positive','integer','scalar'});
validateattributes(G,{'double'},{'nonnegative','integer','scalar'});
validateattributes(grid,{'double'},{'row','integer','nonnegative','nonempty'});
[K,L]=size(C);
assert(K==size(W,1) && mod(P,size(W,2))==0 && all(abs(W(:))==1));
assert(isequal(grid,0:max(grid)) && G>=max(grid),'Insufficient guard or invalid search.');
assert(all(abs(C(:))==1) && isequal(C*C.',L*eye(K)),'Check bipolar code energy.');
f.K=K; f.L=L; f.P=P; f.N=N; f.G=G; f.grid=grid; f.code=C;
f.A=P*L; f.Q=N*L; f.F=f.A+G+f.Q; f.capture=f.F+max(grid);
f.symbols=repmat(W,1,P/size(W,2));
f.pilot=cdma_spread(f.symbols,C);
f.Eb=sum(C.^2,2);
assert(isequal(size(f.pilot),[K f.A]) && all(sum(f.pilot.^2,2)==P*f.Eb));
% A lag d selects d+1:d+A. The latest such window is before the data.
assert(f.A+max(grid)<f.A+G+1 && f.A+G+max(grid)+f.Q==f.capture);
end

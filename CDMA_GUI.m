function varargout=CDMA_GUI()
% CDMA_GUI Start CDMA Studio, leaving the caller's path and workspace intact.
root=fileparts(mfilename('fullpath'));
state=rng; restore=onCleanup(@()rng(state));
app=studio.App(root);
if nargout,varargout{1}=app;end
end
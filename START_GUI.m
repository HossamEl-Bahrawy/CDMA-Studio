function varargout=START_GUI()
% START_GUI MATLAB launcher. Press Run from the extracted project root.
app=CDMA_GUI();
if nargout,varargout{1}=app;end
end
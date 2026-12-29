%% START_HERE - M-Sequence CDMA project setup
% Run this script once after opening the extracted project.
clc;
matlabFolder = fileparts(mfilename('fullpath'));
projectRoot = fileparts(matlabFolder);
addpath(genpath(matlabFolder));
fprintf('M-Sequence CDMA project paths added.\n');
fprintf('Project root: %s\n', projectRoot);
fprintf('Core functions are now available on the MATLAB path.\n');

%% START_HERE - Gold CDMA project setup
clc;
matlabFolder = fileparts(mfilename('fullpath'));
projectRoot = fileparts(matlabFolder);
addpath(genpath(matlabFolder));
fprintf('Gold CDMA MATLAB paths added.\n');
fprintf('Project root: %s\n',projectRoot);
fprintf('First run: Tests/run_gold_code_validation.m\n');

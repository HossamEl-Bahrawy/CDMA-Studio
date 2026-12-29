function setup_phase6_paths()
% Add Phase 6 and bundled, unchanged project code dependencies.
phaseFolder = fileparts(mfilename('fullpath'));
addpath(phaseFolder);
addpath(fullfile(phaseFolder,'Dependencies'));
end

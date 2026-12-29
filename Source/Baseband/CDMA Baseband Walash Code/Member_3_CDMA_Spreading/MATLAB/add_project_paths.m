function [hasMember1, hasMember2] = add_project_paths()
% ADD_PROJECT_PATHS  Put Member 1 and Member 2 MATLAB folders on the path.
%
%   [hasMember1, hasMember2] = add_project_paths()
%
%   Looks in the project root (the folder that contains
%   Member_3_CDMA_Spreading) for any sub-folder whose MATLAB/ directory
%   holds generate_walsh_codes.m (Member 1) or generate_user_data.m
%   (Member 2) and adds it to the MATLAB path. Folder names do not matter.
%
%   Expected layout:
%     <project root>/
%       Member_1_Walsh_Codes/MATLAB/generate_walsh_codes.m
%       <Member 2 folder>/MATLAB/generate_user_data.m
%       Member_3_CDMA_Spreading/MATLAB/   (this file)

    here        = fileparts(mfilename('fullpath'));
    projectRoot = fullfile(here, '..', '..');

    entries = dir(projectRoot);
    for e = 1:numel(entries)
        name = entries(e).name;
        if ~entries(e).isdir || name(1) == '.'
            continue;
        end
        matlabDir = fullfile(projectRoot, name, 'MATLAB');
        if exist(fullfile(matlabDir, 'generate_walsh_codes.m'), 'file') == 2 || ...
           exist(fullfile(matlabDir, 'generate_user_data.m'), 'file') == 2
            addpath(matlabDir);
        end
    end

    hasMember1 = exist('generate_walsh_codes', 'file') == 2;
    hasMember2 = exist('generate_user_data',  'file') == 2;
end

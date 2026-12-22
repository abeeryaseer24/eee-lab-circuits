% Runs the three studies and writes tables and plots into each results folder
here = fileparts(mfilename('fullpath'));
addpath(fullfile(here,'grid'), fullfile(here,'solar'), fullfile(here,'traffic'));
diary(fullfile(here,'run_log.txt')); diary on
tic; ufls_study; backup_study; gulshan2_signal; fprintf('finished in %.0f s\n', toc)
diary off

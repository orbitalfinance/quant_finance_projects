function outputArg1 = path_to_data()

%PATH_TO_DATA 
% Output: dataset folder path using realtive paths to avoid problems between users

% Get the path to the directory of the currently executing script
current_file_path = mfilename('fullpath');
[current_file_folder, ~, ~] = fileparts(current_file_path);

cd(current_file_folder);
dataset_folder = fullfile(current_file_folder, '..', 'Dataset');
outputArg1 = dataset_folder;

end


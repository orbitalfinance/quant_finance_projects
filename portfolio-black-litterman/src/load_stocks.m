function [stocks_map] = load_stocks(dataset_folder)


% Function used to create a stocks map reading csv files from a folder with path
% passed as input dataset_folder

% Inputs: dataset_folder path of the folder with .csv files to read

% Outputs: stocks map, {key, value} pair with key name of the stock and
% value a table containing data of the stock.

stocks_list_files = dir(fullfile(dataset_folder, '*.csv'));

stocks_map = containers.Map;

% Loop to read all the stocks
for i = 1:length(stocks_list_files)
    
    stock_name = stocks_list_files(i).name;
    stock_path = fullfile(dataset_folder, stock_name);
    
    % Stock's reading
    stock_table =load_one_stock(stock_path);

    % Create a variable with the  stock_name using eval
    stocks_map(strtok(stock_name, '.'))= stock_table;
    
end

end


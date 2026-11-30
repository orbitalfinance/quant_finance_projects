function [dates,names,returns,cap] = extract_data(stocks_map)

% Function used to exract useful data from a stock map formatted according
% to some criteria. Used to not extract data of one stock at time 

% Inputs: stocks map {key,value}, value is a MatLab table, key is a
% string corresponding to the name of the stock

% Outputs: in order array of dates, array of names, matrix of retuns (each
% column a stock), matrix of capitalisation (each column a stock)

map_keys=keys(stocks_map);
names=[];
returns=[];
cap=[];

for i=1:length(map_keys)
    
    if i==1
        dates=stocks_map(map_keys{i}).Date;
        dates = strrep(dates, 'T', ' ');
        dates = strrep(dates, 'Z', '');
        dates = datetime(dates);
    end
   
   % Get the variable names of the table
    
    variable_names = stocks_map(map_keys{i}).Properties.VariableNames;
    % Check if 'MonthTotalReturn' is among the variable names
    if ismember('MonthTotalReturn', variable_names) && ismember('CompanyMarketCap', variable_names)
       stock_MonthTotalReturn= (stocks_map(map_keys{i}).MonthTotalReturn)/100;
       returns=[returns,stock_MonthTotalReturn];
       cap=[cap,stocks_map(map_keys{i}).CompanyMarketCap];
       names=[names,string(map_keys{i})];
    else
        continue;
    end

end


function [] = plot_stocks(stock_table,stock_name)


if istable(stock_table)

    if nargin < 2
        stock_name_csv=stock_table.Instrument(1);
        name= split(string(stock_name_csv), '.');
        stock_name=name{1};
    end
    
    % Plotting one stock

    dates= stock_table.Date;
    % Remove the 'T' and 'Z' characters to match the datetime format
    dates = strrep(dates, 'T', ' ');
    dates = strrep(dates, 'Z', '');
    dates = datetime(dates);

  
    % Check if 'MonthTotalReturn' is among the variable names
    if ismember('MonthTotalReturn', stock_table.Properties.VariableNames)
        data=stock_table.MonthTotalReturn/100;
        plot(dates, data)
        xlabel('Dates');
        title('Plot : MonthTotalReturn ' +string(stock_name));
        xlim([min(dates)-years(1), max(dates)+years(1)]);
        ylim("auto")
        xticks(datetime(year(dates(1)) :1:year(dates(end)), 1, 1));
    else
        data=stock_table.PriceClose;
        plot(dates, data)
        xlabel('Dates');
        title('Plot : Closing price '  +string(stock_name));
        xlim([min(dates)-years(1), max(dates)+years(1)]);
        ylim("auto")
        xticks(datetime(year(dates(1)) :1:year(dates(end)), 1, 1));
    end

    
else
    disp("Input format-error") 

end


end


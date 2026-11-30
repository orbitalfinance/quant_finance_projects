function [] = subplots_stocks(stocks_map)

stocks_keys=keys(stocks_map);
tiledlayout(ceil(length(stocks_keys)/2),2);
for i = 1:length(stocks_keys)
    nexttile
    plot_stocks(stocks_map(stocks_keys{i}),stocks_keys{i})
end
    
end


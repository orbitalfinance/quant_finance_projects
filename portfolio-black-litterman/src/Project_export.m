% Plain-text export of Project.mlx (MATLAB Live Script), generated for reading on GitHub.
% The original live script, with its outputs, is Project.mlx in this folder.


%% Quantitative Finance: Assignment Asset Management ( AA 2023-2024)
% Deadline: 10/01/2024
% Professors:
% Azzone Michele
% Barucci Emilio
% Group 4
% Cupi Riccardo
% Mancuso Santo
% Nebiolo Edoardo
% Riparbelli Andrea

%% Loading data
%% Cleaning Workspace
clc
clear all
close all

% Path to the .CSV files folder
dataset_folder = path_to_data();

% Extract stocks useful data
[dates,names,returns,cap]=extract_data(load_stocks(dataset_folder));

% S&P 500 used as proxy for market returns (financial instrument or an index
% that is used to represent the performance or behavior of the overall market)

spx=load_one_stock(dataset_folder + "/SPX.csv");
spx_pc=spx.PriceClose;
spx_returns = [0;diff(spx_pc) ./ spx_pc(1:end-1)];



%% Displaying data
% Plot stocks returns together
figure()
plot(dates,returns*100)
ylabel("Returns (%)")
xlabel("Time (Years)")
legend(names)

hold on 
plot(dates,spx_returns*100, 'DisplayName','SPX')
hold off
% Plot proxy PriceClose
figure()
plot(dates,spx.PriceClose)
ylabel("PriceClose ($)")
xlabel("Time (Years)")
title("S&P 500 - PriceClose")
% Plot proxy returns
figure()
plot(dates,spx_returns*100)
ylabel("Returns (%)")
xlabel("Time (Years)")
title("S&P 500 - Returns")

% Plot stocks separately
figure()
subplots_stocks(load_stocks(dataset_folder))


%% Question 1
% Provide a brief description of each of the stock included in your dataset (maximum 2 lines per stock). E.g., sector, company structure, and balance sheet data (use information available online).
% Si fornisce di seguito una breve descrizione delle sei aziende presenti nel dataset 
% BorgWarner Inc (BWA) : Market Cap: 8.283B; Settore: Automotive; Descrizione: Fornitore di sistemi e tecnologie per veicoli a combustione, ibridi, elettrici; P/E Ratio: 8.31; EPS: 4.10; Beta (5-years): 1.35; ROE: 15.88%; D/E Ratio: 0.6426  
% Fiserv Inc (FI): Market Cap: 79.07B; Settore: Technology/ITS; Descrizione: Fornitore globale di soluzioni tecnologiche per i pagamenti e i servizi finanziari.; P/E Ratio: 15.58 EPS: 4.77; Beta (5-years): 0.93; ROE: 9.88%; D/E Ratio: 0.7708 
% Monster Beverage Corporation (MNST): Market Cap: 59.81B; Settore: Beverages-nAlc; Descrizione: Produce e commercializza bevande energetiche e non alcoliche; P/E Ratio: 31.65; EPS: 1.48; Beta (5-years): 0.76; ROE: 21.32%; D/E Ratio (2022/09): 0.69
% Healthpeak Properties, Inc (PEAK): Market Cap: 10.85B; Settore: Real Estate; Descrizione: Società attiva nel settore immobiliare sanitario; P/E Ratio: 63.29; EPS: 0.44; Beta (5-years): 1.05; ROE: 3.8%; D/E Ratio (2022/09): 0.9767 
% Regional Financial Corporation (RF): Market Cap: 18.03B; Settore: Servizi finanziari; Descrizione: Offre servizi bancari al dettaglio; P/E Ratio: 9.7; EPS: 2.41; Beta (5-years): 1.24; ROE: 15.13%; D/E Ratio: N/A 
% The Southern Company (SO): Market Cap: 78.10B; Settore: Utilities; Descrizione: Produce e distribuisce energia elettrica; P/E Ratio: 17.83; EPS: 6.07; Beta (5-years): 0.85; ROE: 8.21%; D/E Ratio(2022/09): 1,77

%% Question 2
% Estimate historical mean and variance covariance matrix of the stocks in your dataset with the methods described below:
% Estimate the vector of averages with an exponential average (lambda=0.01).
% Estimate the covariance matrix of the stocks in your dataset with a Shrinkage toward Constant Correlation approach (consider k=0.3).
%  1. Mean estimation
number_stock=length(names);

% Media campionaria
mu_hist=round(mean(returns)',4);

% Exponential average 
lambda=0.01;
N=length(returns);
t=1:N;
mu_exp= round(sum(returns(:,1:number_stock).*(exp(-lambda*(N-t)))'/sum(exp(-lambda*(N-t))))',4);

% Variazione percentuale logaritmica tra le due medie
var_mu_log=(log(mu_hist)-log(mu_exp))./log(mu_hist)*100;

mu_table=table(names',mu_hist,mu_exp,var_mu_log);
disp(mu_table);

% 2. Coviance matrix estimation
%% Covarianza campionaria
Sigma=cov(returns);

%% Shrinkage toward Constant Correlation approach
k=0.3;

Correlations= corr(returns(:,1:number_stock));
rho=(sum(sum(Correlations))-number_stock)/(number_stock*(number_stock-1)); % Si sottrae il numero di stocks per non tenere conto della correlazione sulla diagonale pari a 1
dev_st=sqrt(diag(Sigma)); % Deviazioni standard
Correlations_CC=ones(size(Correlations))*rho+(1-rho)*diag(ones(number_stock,1));

% Covariance matrix obtained in the CC approach 
Sigma_CC=diag(dev_st)*Correlations_CC*diag(dev_st);

% Covariance matrix obtained in the SCC approach 
Sigma_SCC=(1-k)*Sigma+k*Sigma_CC;
Corr_SCC=inv(diag(dev_st))*Sigma_SCC*inv(diag(dev_st));

% Variance-Covariance matrices visualisation

figure();

subplot(1, 3, 1);
imagesc(Correlations);
colorbar('off');
title('Sample estimation');
xlabel('Assets');
ylabel('Assets');
daspect([1 1 1]);

subplot(1, 3, 2);
imagesc(Correlations_CC);
colorbar('off'); 
title('Constant Correlation approach (CC)');
xlabel('Assets');
daspect([1 1 1]);

subplot(1, 3, 3);
imagesc(Corr_SCC);
colorbar('off');
title('Shrinkage toward Constant Correlation Approach (SCC)');
xlabel('Assets');
daspect([1 1 1]);

% Creating a colorbar manually for all subplots
h = colorbar('southoutside');
set(h, 'Position', [0.15, 0.1, 0.7, 0.03]); % Adjust position of the colorbar
colormap('jet'); % Change the colormap

% Adding a global title to the figure using annotation
annotation('textbox', [0 0.9 1 0.1], 'String', 'Comparison of stock correlation matrices using different approaches', 'FontSize', 14, 'FontWeight', 'bold', 'HorizontalAlignment', 'center', 'LineStyle', 'none');


%% Question 3
% Plot the efficient portfolio frontier in the standard deviation-mean space with a risk-free asset with annual return Rf=0.02. 
% 1. Efficient portfolio frontier in the standard deviation-mean space with a risk-free asset with annual return Rf=0.02.
% Montly return of the Risk-free asset
Rf=0.02/12;

% N risky assets+ risk-free asset frontier
% Markovitz constants with risk free asset
A= (ones(number_stock,1)')*(Sigma_SCC\mu_exp);
B=mu_exp'*(Sigma_SCC\mu_exp);
C=ones(number_stock,1)'*(Sigma_SCC\ones(number_stock,1));
K=B-2*A*Rf+C*Rf^2;

m_r=linspace(Rf,0.06,100);
Var_Rf=(m_r-Rf).^2/K;

figure()
plot(sqrt(Var_Rf),m_r)
title('Portfolio frontier');
xlabel('Standard deviation');
ylabel('Expected return');
legend("N risky assets w/ risk-free asset",'Location', 'northwest')
% Tangent portfolio visualisation
w_eff=round((Sigma_SCC\(mu_exp-Rf))/sum(Sigma_SCC\(mu_exp-Rf)),4)

% 2. Tangent portfolio  and N risky assets frontier
hold on

% Tangent portfolio displaying
rend_tan=w_eff'*mu_exp;
Var_tan=(rend_tan-Rf).^2/K;
scatter(sqrt(Var_tan),rend_tan,50,'filled','DisplayName', 'Tangent portfolio')

% Markovitz constants without risk-free asset
AA= (ones(number_stock,1)')*(Sigma_SCC\mu_exp);
BB=mu_exp'*(Sigma_SCC\mu_exp);
CC=ones(number_stock,1)'*(Sigma_SCC\ones(number_stock,1));
DD=BB*CC-AA^2;

g=(BB*(Sigma_SCC\ones(number_stock,1))-AA*(Sigma_SCC\mu_exp))/DD; % round(sum(g))==1
h=(CC*(Sigma_SCC\mu_exp)-AA*(Sigma_SCC\ones(number_stock,1)))/DD; % round(sum(h))==0

Var_risk=@(m) CC/DD*(m-AA/CC).^2+1/CC;

m=linspace(0,0.06,100);

plot(sqrt(Var_risk(m)),m,'g','DisplayName', 'Only risky assets')

% Displaying MVP portfolio 
MVP=AA/CC;
Var_MVP=1/CC;
scatter(sqrt(Var_MVP),MVP,50,'filled','DisplayName', 'MVP')


%% Question 4
% Plot the efficient portfolio frontier (in the standard deviation-mean space) with the same risky and risk-free assets but imposing two different constraints:
% Tthe sum of portfolios weights of the first and second stock in your dataset is equal to 50%.
% The portfolio weights are above 10% for each stocks.
% 1.  1st constraint w1+w2=0.5
% Setting constraint
Aeq=[(mu_exp-Rf)';[1,1,0,0,0,0]];
w_min=Sigma_SCC\ones(number_stock,1)/C;

Var_contr_1=zeros(1,length(m_r));

% Set options to suppress output oprimisation
options = optimoptions('fmincon', 'Display', 'off');

for i=1:length(m_r)
    beq=[m_r(i)-Rf;0.5];
    ww=fmincon(@(ww) ww'*Sigma_SCC*ww,w_min,[],[],Aeq,beq,[],[],[],options);
    Var_contr_1(i)=ww'*Sigma_SCC*ww;
end

plot(sqrt(Var_contr_1),m_r,'-','DisplayName'," 1st constraint");
% Displaying MVP portfolio 
[Var_MVP_c1, minIndex] = min(Var_contr_1);
MVP_c1=m_r(minIndex);
scatter(sqrt(Var_MVP_c1),MVP_c1,50,'filled','DisplayName', 'MVP_c1')

% 2.  2nd constraint w_i > 0.1 , i =1,...., number stocks
% Setting constraint
lb=ones(1, number_stock)*0.1; % lower bound
Aeq=(mu_exp-Rf)';

w_min=Sigma_SCC\ones(number_stock,1)/C; % initial condition
m_r_c2=linspace(Rf,0.06,100);

% Set options to suppress output oprimisation
options = optimoptions('fmincon', 'Display', 'off');

Var_contr_2=zeros(1,length(m_r));
ww_saved=zeros(number_stock,length(m_r));

flag=0;

for i=1:length(m_r_c2)
    beq=m_r_c2(i)-Rf;
    ww=fmincon(@(ww) ww'*Sigma_SCC*ww,w_min,[],[],Aeq,beq,lb,[],[],options);
    
    % Finding portfolio with at least one weight bigger than 0.1
    if any(round(ww,4) ~= 0.1) && flag == 0
        index=i;
        all_lb_dev= sqrt(Var_contr_2(index-1));
        all_lb_ret= m_r_c2 (index-1);
        flag=1;
    end

    Var_contr_2(i)=ww'*Sigma_SCC*ww;
end
plot(sqrt(Var_contr_2),m_r_c2,'-','DisplayName'," 2nd constraint");

%  3.  Comment on the frontier portfolio with 0.5% monthly expected return
Var=linspace(0,0.35,100);
exp_ret=0.005*ones(1,length(Var));
plot(Var,exp_ret,'-.','DisplayName'," Commented expected return")

scatter(all_lb_dev,all_lb_ret,50,'filled','DisplayName', 'All 0.1 portfolio')


%% Question 5
% Estimate CAPM alpha and beta for your stocks, use the returns of the S&P 500 (you should obtain returns from S&P 500 prices) as proxy for the market returns..
% Assume Rf=0.02  ( Annual?).
% 1. Estimate CAPM alpha and beta for your stocks
Rf=0.02/12;

%% 1.1 Market total return
Market_ret=spx_returns;

figure()
plot(dates,Market_ret,'-',LineWidth=1)
xlabel("Time (Years)")
ylabel("Expected market return")
title("Market returns")
hold on
alpha=zeros(1,length(names))';
beta=zeros(1,length(names))';
alpha_p=zeros(1,length(names))';
beta_p=zeros(1,length(names))';

for i=1:length(names)

    lm=fitlm(Market_ret-Rf,returns(:,i)-Rf);

    alpha(i)=lm.Coefficients.Estimate(1);
    beta(i)=lm.Coefficients.Estimate(2);
    
    alpha_p(i)=lm.Coefficients.pValue(1);
    beta_p(i)=lm.Coefficients.pValue(2);
end

ab_table=table(names', alpha,alpha_p,beta,beta_p);
disp(ab_table);


%% Question 6
% Compute market implicit returns Π in a Black Litterman framework and compute the market portfolio (assuming that the market comprises only of your 6 stocks).
% Last capitalisation available
total_cap=sum(cap(end,:),2);

% Market portfolio
w_mkt=round(cap(end,:)'/total_cap,4)
% Market implicit equilibrium excess returns
tau=1;
PI=tau*Sigma_SCC*w_mkt; 

mu_table_BL=table(mu_hist,PI,w_mkt,w_eff);
disp(mu_table_BL);


%% Question 7
% Formulate at least two Black Litterman views for the returns of the stocks in your portfolio for January 2024 (for formulating the views you can use historical averages, news and or public balance sheet data). Comment on the Black Litterman portfolio obtained when considering your views.
% 1. 1st view : Historical  and Exponential (weighed) averages
% Historica mean used as a view 
disp(table(names',mu_hist,mu_exp,PI));
Sigma_SCC 
Corr_SCC

% For the fist view the historical and exponential (weighed) averages will be used . As known, the exponential average gives more more importance to the recent findings and less and less weight to the older ones. So, it will be considered more reliable for a short-term forecast  than the historical average. In the following, a certainty of 0.1 will be given to the historical average and 0.3 to the weighted average. The choice of these values was made by highlighting the difference in terms of confidence mentioned above and by trying to respect not to be too unbalanced, having noticed a substantial difference between the calculated averages and the implied market returns.
% The stocks on which the forecast will be made will be 
% Monster Beverage( MNST), a security which, as we have seen, presents a not too important correlation and which will therefore be less affected by the variations of the other securities. Moreover, its yield is the highest, so a possible view on this stock could only do the portfolio good.
% Fiserv Inc (FI)  and The Southern Company (SO) : For these two securities, it will be assumed that the difference between the returns will be almost constant with time and equal to the difference between the returns calculated with the historical average with a certanty of 60%. It can be seen that these two securities have the lowest variances among the six stocks available and that the averages (historical and weighted) are almost equal, underlining how the returns have remained stable over time and have not presented any major shocks. 
% Post-delivery correction (made after the submission, see CORRECTIONS.md): the uncertainty matrix Omega in the code below now has one (1-c)/c factor per view on its diagonal. The submitted line divided two vectors with /, which gives a single least-squares scalar. The outputs saved in this file are still those of the submitted run until the script is run again.
% View with historical average
Q=[mu_hist(3);mu_hist(2)-mu_hist(6)];
Certainty=[0.1,0.6];
P=[0 0 1 0 0 0;0 1 0 0 0 -1];

Omega=diag(diag(P*Sigma_SCC*P').*((1-Certainty)./Certainty)'); % Post-delivery correction: one (1-c)/c factor per view on the diagonal (was P*Sigma_SCC*P'*((1-Certainty)*1/Certainty), a single least-squares scalar)

PI_new= inv(inv(tau*Sigma_SCC)+P'*inv(Omega)*P)*(inv(tau*Sigma_SCC)*PI+P'*inv(Omega)*Q);
Sigma_new=inv(inv(Sigma_SCC)+P'*inv(Omega)*P);
w_new_hist=round((Sigma_new\PI_new)/sum(Sigma_new\PI_new),4) % Normalizzazione poichè ci interessa il portafoglio di frontiera sum(w)=1

% Post-delivery correction (made after the submission, see CORRECTIONS.md): in the code below Omega_exp has the per-view diagonal form, and w_new_exp now uses Sigma_new_exp and PI_new_exp in both numerator and normalisation (the submitted line used Sigma_new and PI_new, so the weights did not sum to 1). The outputs saved in this file are still those of the submitted run until the script is run again.
% View with exponential average
Q_exp=[mu_exp(3);mu_hist(2)-mu_hist(6)];
Certainty_exp=[0.3,0.6];
P_exp=[0 0 1 0 0 0;0 1 0 0 0 -1];

Omega_exp=diag(diag(P_exp*Sigma_SCC*P_exp').*((1-Certainty_exp)./Certainty_exp)'); % Post-delivery correction: one (1-c)/c factor per view on the diagonal (was P_exp*Sigma_SCC*P_exp'*((1-Certainty_exp)*1/Certainty_exp))

PI_new_exp= inv(inv(tau*Sigma_SCC)+P_exp'*inv(Omega_exp)*P_exp)*(inv(tau*Sigma_SCC)*PI+P_exp'*inv(Omega_exp)*Q_exp);
Sigma_new_exp=inv(inv(Sigma_SCC)+P_exp'*inv(Omega_exp)*P_exp);
w_new_exp=round((Sigma_new_exp\PI_new_exp)/sum(Sigma_new_exp\PI_new_exp),4) % Post-delivery correction: Sigma_new_exp and PI_new_exp (was Sigma_new and sum(Sigma_new\PI_new), weights did not sum to 1)
w_view_1=table(w_new_hist,w_new_exp);
disp(w_view_1)

% Nonostante la certezza della view con media esponenziale sia maggiore l'influenza della riduzione del rendimento atteso fa si che il portafoglio risulti più diversificato rispetto al caso con media storica ma comunque molto concentrato sul terzo titolo.
% 2nd view: 
% Healthpeak Properties, Inc (PEAK) : 
% "Questa combinazione unisce due piattaforme leader, portandole al livello successivo per creare un'azienda focalizzata unicamente sulla scoperta e sulla fornitura di servizi sanitari, un campo di gioco ampio e attraente con una forte crescita secolare", ha affermato Scott Brinker, Presidente e Amministratore delegato di Healthpeak. " 
% Si prevede che la fusione genererà sinergie a regime di almeno 40 milioni di dollari entro la fine del primo anno e fino a 60 milioni di dollari entro la fine del secondo anno.
% (1 nov 2023) Fonte: Market Line, news Refinitiv
% L'euforia della notizia  ha portato gli investitori ad aumentare il peso delle loro posizioni sull'azienda  nel mese di novembre e ciò non potrebbe che avere un impatto positivo sui rendimenti dei mesi successivi a partire da dicembre 2023 e nel primo trimestre del 2024.
% Supporemo quindi che il titolo abbia nel mese di dicembre un rendimento del 4%, inferiore e pari a circa il 30% rispetto a quello del mese di novembre  ma superiore rispetto al 2% del mese di ottobre. Supporemo una certezzadel 40 % ( elevato grado di fiducia della fonte di provenienza)
% Post-delivery correction (made after the submission, see CORRECTIONS.md): the certainty of the PEAK view is set to 0.4, the 40% stated above and in the report (the submitted code used 0.6); Omega_c2 is written in the per-view diagonal form, which gives the same value for a single view. The outputs saved in this file are still those of the submitted run until the script is run again.
Q_c2=0.04;
Certainty_c2=0.4; % Post-delivery correction: 40% as stated above and in the report (was 0.6)
P_c2=[0 0 0 1 0 0];

Omega_c2=diag(diag(P_c2*Sigma_SCC*P_c2').*((1-Certainty_c2)./Certainty_c2)'); % Post-delivery correction: per-view diagonal form, same value for a single view (was P_c2*Sigma_SCC*P_c2'*((1-Certainty_c2)*1/Certainty_c2))

PI_new_c2= inv(inv(tau*Sigma_SCC)+P_c2'*inv(Omega_c2)*P_c2)*(inv(tau*Sigma_SCC)*PI+P_c2'*inv(Omega_c2)*Q_c2);
Sigma_new_c2=inv(inv(Sigma_SCC)+P_c2'*inv(Omega_c2)*P_c2);
w_new_c2=(Sigma_new_c2\PI_new_c2)/sum(Sigma_new_c2\PI_new_c2) 

% 2. 3rd view: Garch projection on BWA
% Post-delivery correction (made after the submission, see CORRECTIONS.md): Omega_garch is written in the per-view diagonal form, which gives the same value for a single view, so this result does not change.
%% View only on BWA
Q_garch=0.01556;
Certainty_garch=0.3;
P_garch=[1 0 0 0 0 0];

Omega_garch=diag(diag(P_garch*Sigma_SCC*P_garch').*((1-Certainty_garch)./Certainty_garch)'); % Post-delivery correction: per-view diagonal form, same value for a single view (was P_garch*Sigma_SCC*P_garch'*((1-Certainty_garch)*1/Certainty_garch))

PI_new_garch= inv(inv(tau*Sigma_SCC)+P_garch'*inv(Omega_garch)*P_garch)*(inv(tau*Sigma_SCC)*PI+P_garch'*inv(Omega_garch)*Q_garch);
Sigma_new_garch=inv(inv(Sigma_SCC)+P_garch'*inv(Omega_garch)*P_garch);
w_new_garch=(Sigma_new_garch\PI_new_garch)/sum(Sigma_new_garch\PI_new_garch) 


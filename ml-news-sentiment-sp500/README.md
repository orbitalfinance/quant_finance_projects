# S&P 500 News Headlines Classifier

**Can the Google News headlines about a company tell whether its stock closes up or down? Six text classifiers, from bag-of-words to a fine-tuned DistilBERT, on 20,486 labelled ticker-days.**

![Python](https://img.shields.io/badge/Python-3.10-3776AB?logo=python&logoColor=white)
![Jupyter](https://img.shields.io/badge/Jupyter-Colab-F37626?logo=jupyter&logoColor=white)
![scikit-learn](https://img.shields.io/badge/scikit--learn-BoW%20models-F7931E?logo=scikitlearn&logoColor=white)
![Transformers](https://img.shields.io/badge/DistilBERT-ktrain-FFD21E?logo=huggingface&logoColor=black)
![Topic](https://img.shields.io/badge/Topic-NLP%20for%20finance-555555)

<p align="center"><img src="figures/accuracy_by_model.png" width="700"></p>
<p align="center"><i>Accuracy of every model on held-out headlines, against the 52.5% share of the majority class (dashed line). Built from the saved notebook results and the included binary dataset.</i></p>

## At a glance

| | |
|---|---|
| **Course** | Machine Learning and Text Mining, Master in Quantitative Finance, POLIMI Graduate School of Management |
| **Team** | Muzamil Babar, Santo Mancuso, Riccardo Scalia, Ilaria Scotta |
| **Year** | a.y. 2023-2024 (June 2024) |
| **Tools** | Python, BeautifulSoup, yfinance, NLTK, scikit-learn, XGBoost, gensim, ktrain / DistilBERT, Google Colab |
| **Data** | Google News RSS headlines for the S&P 500 constituents, daily closes from Yahoo Finance |
| **Key result** | All models reach **about 54-55% accuracy**, only slightly above the 52.5% majority class: daily headlines carry little signal on the price move |

> **Post-delivery corrections:** this project was corrected after submission. See [CORRECTIONS.md](CORRECTIONS.md); the original version is at the git tag [`as-submitted`](https://github.com/orbitalfinance/quant_finance_projects/tree/as-submitted).

## Overview

Markets react to news, so a natural question is whether the text of the headlines about a company already says if its stock will close up or down. The project builds its own text dataset: for each S&P 500 constituent it collects the Google News headlines, removes company names and noise, and labels each day of news with the direction of that day's close-to-close price change. It then compares three families of text classifiers on the same task: linear and tree models on **bag-of-words** counts, a Logistic Regression on averaged **pretrained word embeddings**, and a fine-tuned **DistilBERT** transformer. The main task is binary (`positive` / `negative`); a 3-class version with a `no_change` band was also prepared.

## Workflow

```mermaid
flowchart LR
    A["S&P 500 tickers<br/>from Wikipedia"] --> B["Google News RSS<br/>headlines per ticker"]
    B --> C["Clean text<br/>remove names, tickers, stopwords"]
    C --> D["Label with yfinance<br/>daily close change"]
    D --> E["Features<br/>bag-of-words / embeddings / tokens"]
    E --> F["Models<br/>LogReg, SVM, XGBoost, DistilBERT"]
    F --> G["Evaluation<br/>accuracy, confusion matrix"]
```

## Method

### 1. Data collection and cleaning

- **Universe:** the S&P 500 constituents (ticker and company name) are read from the [Wikipedia list](https://en.wikipedia.org/wiki/List_of_S%26P_500_companies) with `pandas.read_html`. The tickers are also saved in `src/sp500_tickers.csv` (503 tickers).
- **Headlines:** for every ticker, the Google News RSS feed (`news.google.com/rss/search?q=<ticker>`) is parsed with BeautifulSoup. Title and publication date are extracted, and all the headlines of the same day are joined into one document. A 15 s pause between requests avoids being blocked. Google News only returns a limited window of recent articles per query, so the dataset is made large by querying the whole index rather than one company over a long period.
- **Prices:** one year of daily closing prices per ticker is downloaded from Yahoo Finance with `yfinance`.
- **Cleaning:** each document keeps only the words that can carry sentiment, not the company identity: the news source (`- Source |`) and any text in brackets are removed, as well as company names (full names and their significant single words, e.g. "Apple" and "Apple Inc."), tickers, words containing digits, NLTK English stopwords and punctuation; everything is lower case.

### 2. Labelling

The cleaned news of a day is joined (inner join on the date) with the daily close-to-close price change of the same stock. Let $`C_t`$ be the closing price on day $`t`$ and $`\Delta C_t = C_t - C_{t-1}`$. The binary label (`treat_data_bi`) is the sign of the change:

```math
y_t^{\mathrm{bin}} =
\begin{cases}
\mathrm{positive} & \text{if } \Delta C_t > 0 \\
\mathrm{negative} & \text{otherwise}
\end{cases}
```

The 3-class label (`treat_data`) adds a neutral band of 0.5% of the close, with threshold $`\tau = 0.005`$:

```math
y_t^{\mathrm{3c}} =
\begin{cases}
\mathrm{positive} & \text{if } \left| \Delta C_t \right| / C_t > \tau \ \text{and}\ \Delta C_t > 0 \\
\mathrm{negative} & \text{if } \left| \Delta C_t \right| / C_t > \tau \ \text{and}\ \Delta C_t < 0 \\
\mathrm{no\_change} & \text{otherwise}
\end{cases}
```

- $`C_t`$: closing price of the stock on the publication date $`t`$ of the headlines;
- $`\Delta C_t`$: close-to-close change from the previous trading day;
- $`\tau`$: width of the neutral band, as a fraction of the close.

### 3. Bag-of-words features

Each document becomes a vector of word counts over a vocabulary learned on the training set (`CountVectorizer`, English stopwords, words appearing in at least 3 documents: 5,078 words). Stacking the $`n`$ documents gives the sparse document-term matrix

```math
X \in \mathbb{N}^{n \times V}, \qquad X_{ij} = \text{number of times word } j \text{ appears in document } i
```

- $`n`$: number of documents (ticker-days), $`V = 5078`$: vocabulary size;
- row $`\boldsymbol{x}_i`$ is the feature vector of document $`i`$; word order is ignored.

### 4. Logistic Regression, L2 and L1

Logistic Regression models the probability that the stock closes up as a sigmoid of a linear score of the word counts:

```math
P\left( y = 1 \mid \boldsymbol{x} \right) = \sigma\left( \boldsymbol{w}^\top \boldsymbol{x} + b \right), \qquad \sigma(z) = \frac{1}{1 + e^{-z}}
```

The weights minimise the log-loss plus a penalty. scikit-learn's default is the L2 (ridge) penalty; the L1 (lasso) version, solved with `saga`, sets many word weights exactly to zero and keeps a sparse set of informative words:

```math
\min_{\boldsymbol{w},\, b}\ \ \Omega(\boldsymbol{w}) + C \sum_{i=1}^{n} \log\left( 1 + e^{-\tilde y_i \left( \boldsymbol{w}^\top \boldsymbol{x}_i + b \right)} \right),
\qquad
\Omega(\boldsymbol{w}) = \tfrac{1}{2} \lVert \boldsymbol{w} \rVert_2^2 \ \ \text{(L2)} \quad \text{or} \quad \lVert \boldsymbol{w} \rVert_1 \ \ \text{(L1)}
```

- $`\boldsymbol{w} \in \mathbb{R}^{V}`$: one weight per word, $`b`$: intercept;
- $`\tilde y_i \in \{-1, +1\}`$: label coded as negative / positive;
- $`C = 1`$ (scikit-learn default): inverse regularisation strength.

A positive weight pushes towards `positive`. The largest weights of the fitted model partly make sense: *gained*, *advances*, *rises*, *outperforms* on the positive side, *slides*, *sinks*, *disappoints* on the negative side.

### 5. Linear SVM trained with SGD

A linear Support Vector Machine looks for the hyperplane $`\boldsymbol{w}^\top \boldsymbol{x} + b = 0`$ with the largest margin between the classes. It is trained with stochastic gradient descent (`SGDClassifier(loss='hinge', penalty='l2', alpha=1e-2)`) on the regularised hinge loss:

```math
\min_{\boldsymbol{w},\, b}\ \ \frac{1}{n} \sum_{i=1}^{n} \max\left( 0,\ 1 - \tilde y_i \left( \boldsymbol{w}^\top \boldsymbol{x}_i + b \right) \right) + \frac{\alpha}{2} \lVert \boldsymbol{w} \rVert_2^2
```

- $`\alpha = 0.01`$: regularisation strength; the prediction is the sign of $`\boldsymbol{w}^\top \boldsymbol{x} + b`$.

### 6. XGBoost

XGBoost (`XGBClassifier(eval_metric='logloss')`) fits an additive ensemble of shallow decision trees on the same bag-of-words counts, each new tree correcting the log-loss errors of the previous ones.

### 7. Document embeddings

Bag-of-words treats *rises* and *gains* as unrelated. Pretrained word embeddings place words with similar meaning close together. Each document is represented by the mean of the vectors of its words that are in the embedding vocabulary, and the result feeds a Logistic Regression:

```math
\boldsymbol{d} = \frac{1}{\lvert T \rvert} \sum_{t \in T} \boldsymbol{e}_t \in \mathbb{R}^{k}
```

- $`T`$: tokens of the document found in the pretrained vocabulary;
- $`\boldsymbol{e}_t`$: pretrained vector of token $`t`$; $`k = 50`$ for GloVe Wikipedia and GloVe Twitter, $`k = 300`$ for word2vec Google News.

### 8. DistilBERT fine-tuning

DistilBERT (`distilbert-base-uncased`) is a smaller, faster version of BERT, a transformer pretrained on large English corpora that reads each word in the context of the whole sentence. The headlines are split into WordPiece tokens (`maxlen=500`; the mean training document is 11 tokens long), a classification head is added on top of the pretrained network, and the whole model is fine-tuned on the labelled documents with `ktrain`, using the 1cycle learning-rate policy (maximum learning rate 5e-5, batch size 6, 6 epochs in the notebook).

### 9. Evaluation

The data is split 80/20 into train and test sets, and the training part is split again 80/20 into train and validation sets for model selection. The metric is accuracy, the share of correctly classified documents:

```math
\mathrm{Accuracy} = \frac{1}{m} \sum_{i=1}^{m} \mathbf{1}\left\{ \hat y_i = y_i \right\}
```

- $`m`$: number of documents in the evaluation set, $`\hat y_i`$: predicted label, $`y_i`$: true label.

The natural benchmark is the **majority-class baseline**, which always predicts `positive`: its accuracy is the share of positive days, $`10748 / 20486 = 0.525`$.

<details><summary>Model settings</summary>

| Family | Representation | Model | Settings |
|---|---|---|---|
| Linear | Bag-of-words (`CountVectorizer`, `min_df=3`, English stopwords) | Logistic Regression | `max_iter=10000` |
| Linear | Bag-of-words | Linear SVM | `SGDClassifier(loss='hinge', penalty='l2', alpha=1e-2)` |
| Linear | Bag-of-words | L1 Logistic Regression | `penalty='l1', solver='saga'` |
| Trees | Bag-of-words | XGBoost | `XGBClassifier(eval_metric='logloss')` |
| Embeddings | Mean of pretrained word vectors per document | Logistic Regression | GloVe Wikipedia 50d, GloVe Twitter 50d, word2vec Google News 300d |
| Transformer | WordPiece tokens, `maxlen=500` | DistilBERT (`distilbert-base-uncased`) via `ktrain` | 1cycle policy, max lr 5e-5, batch size 6 |

</details>

## Results

### Dataset

| Dataset | File | Documents | positive | negative | no_change |
|---|---|---:|---:|---:|---:|
| Binary | `src/completefile_S&P_bi.csv` | 20,486 | 10,748 | 9,738 | - |
| 3-class | `src/completefile_S&P_mc.csv` | 6,176 | 2,302 | 2,052 | 1,822 |

With the binary dataset the bag-of-words vocabulary has 5,078 words. Splits: 8,390 train / 2,098 validation / 4,098 test documents for the first models; the later validation sets (L1, XGBoost, embeddings, DistilBERT) have 3,278 documents.

<table><tr><td><img src="figures/class_balance.png" width="100%"></td><td><img src="figures/corpus_words.png" width="100%"></td></tr><tr><td align="center"><i>Class balance of the two included datasets: the binary one is close to 50/50, with 52.5% positive days. Built from the included CSV files.</i></td><td align="center"><i>After cleaning, the median document has 6 words, and the vocabulary is dominated by earnings coverage. Built from the included binary CSV.</i></td></tr></table>

### Binary classification accuracy

Values are read from the saved notebook outputs (`src/MLproject_final.ipynb`, also in `report/MLproject_final.pdf`).

| Model | Features | Evaluation set | Accuracy |
|---|---|---|---:|
| Logistic Regression | Bag-of-words | test | **0.538** (train 0.751) |
| Linear SVM (SGD, hinge) | Bag-of-words | validation | 0.536 |
| L1 Logistic Regression | Bag-of-words | validation | 0.530 |
| XGBoost | Bag-of-words | validation | 0.536 |
| Logistic Regression | word2vec Google News 300d (mean) | validation | 0.539 |
| DistilBERT (fine-tuned, `ktrain`) | Transformer | validation | **0.546** |
| *Majority class (always `positive`)* | *none* | *full dataset* | *0.525* |

DistilBERT classification report on the validation set: precision 0.54 / 0.55, recall 0.41 / 0.67 for `negative` / `positive`, macro F1 0.54. With the 50-dimensional GloVe vectors the accuracy was about the same as bag-of-words.

<p align="center"><img src="figures/confusion_matrices.png" width="800"></p>
<p align="center"><i>Validation confusion matrices from the saved notebook outputs (rows: true class, columns: predicted). Look at the right column: every model predicts <code>positive</code> most of the time, the SVM almost always.</i></p>

### Overfitting of the transformer

<table><tr><td><img src="figures/distilbert_training_curves.png" width="100%"></td><td><img src="figures/deep_leaning_overfitting_binary.png" width="100%"></td></tr><tr><td align="center"><i>Training vs validation curves of a 10-epoch DistilBERT run on the binary dataset (completed epochs 1-5), redrawn from the training log on the right.</i></td><td align="center"><i>Original training log of the same run.</i></td></tr></table>

The training accuracy grows from 0.53 to 0.81 within six epochs, while the validation accuracy stays at 0.54-0.56 and the validation loss rises after epoch 2: the model memorises the headlines instead of finding a signal that generalises.

### Key takeaways

- All models, from a bag-of-words Logistic Regression to a fine-tuned transformer, reach **about 54-55% accuracy**, only 0.5 to 2 percentage points above always predicting the majority class (52.5% `positive`).
- More data and more cleaning did not move this number, and a much larger model (DistilBERT) only overfits faster.
- Daily headlines alone carry little predictive signal on the price move: prices also depend on macroeconomic, sector and geopolitical news, the market may react before or several days after a headline, and a headline about a company is not necessarily good or bad news for its stock.
- The word weights still make sense in part (e.g. *gained*, *advances*, *rises*, *outperforms* vs *slides*, *sinks*, *disappoints*, *slips*), so some sentiment is captured, just not enough to predict returns.

## Post-delivery corrections

None of the corrections changes an accuracy figure or the conclusion. Details, with the corrected per-class tables, are in [CORRECTIONS.md](CORRECTIONS.md).

| # | Error | Correction | Effect on results |
|---|---|---|---|
| 1 | Classification reports of the SVM and L1 Logistic Regression had their two rows swapped (`target_names` not in scikit-learn's sorted label order) | Names passed in sorted order, saved outputs relabelled | Per-class precision, recall and F1 now refer to the right class; accuracy unchanged |
| 2 | A test line `tickers=["aapl"]` restricted the scraping loop to one ticker | Test line disabled | None on the saved results; a re-run scrapes all tickers |
| 3 | Text said `min_df` = 6, code uses 3 | Text aligned with the code | None |

Not corrected: the train/validation/test split is random rather than chronological, because the saved datasets carry no dates and the 2024 headlines can no longer be downloaded.

## How to run

The notebook was written for **Google Colab** (Python 3.10, T4 GPU). A GPU runtime is recommended for the DistilBERT part; the bag-of-words and embedding parts run on CPU.

1. Open `src/MLproject_final.ipynb` in Colab (or Jupyter) and make sure the working directory is `src/`, so that the CSV files are found. In Colab, upload `completefile_S&P_bi.csv` (and `completefile_S&P_mc.csv` if needed) to the session folder.
2. Run the import cells. Some packages are installed inside the notebook with `!pip` (`nltk`, `ktrain`, `sentence_transformers`, and `transformers==4.37.2`, which `ktrain` needed at the time). After the `transformers` upgrade Colab may ask to restart the runtime.
3. **Skip the scraping.** Downloading the headlines and prices for all the tickers took about **4 hours** (15 s pause per request). The two cells under *Downloading Data* run the download loop and write `finalDataframe.csv` (the loop runs on all S&P 500 tickers). You can skip these two cells and start from the section **Upload excel**, whose cell loads the final binary dataset:

   ```python
   visual_df = pd.read_csv('completefile_S&P_bi.csv', sep=',')
   data_x = visual_df["News"].tolist()
   data_y = visual_df["Labels"].tolist()
   ```

   All the following sections (bag-of-words models, embeddings, DistilBERT) use `data_x` and `data_y` from this cell.
4. The pretrained embeddings are downloaded at runtime with `gensim.downloader` (`glove-wiki-gigaword-50` about 66 MB, `glove-twitter-50` about 200 MB, `word2vec-google-news-300` about 1.7 GB). DistilBERT weights are downloaded from the Hugging Face Hub.
5. For the 3-class experiment, uncomment the *Multiclass classification* cell and load `completefile_S&P_mc.csv` instead of the binary file (this file is separated by `;`):

   ```python
   visual_df = pd.read_csv('completefile_S&P_mc.csv', sep=';')
   ```

To run locally instead of Colab:

```bash
cd ml-news-sentiment-sp500
pip install -r requirements.txt
cd src
jupyter notebook MLproject_final.ipynb
```

The package list in `requirements.txt` follows the 2024 Colab setup; only `transformers` is pinned, as in the notebook, and recent versions of TensorFlow/`ktrain` may need an older environment.

## Data and files not included

| File | Why it is not here | What to do instead |
|---|---|---|
| Turnitin copy of the report and its submission receipt | Plagiarism-check paperwork, not part of the project | Read `report/MLproject_final.pdf`, the PDF export of the notebook as submitted |
| `finalDataframe.csv` | Intermediate file written by the scraping step | Use the final labelled datasets built from it, `src/completefile_S&P_bi.csv` and `src/completefile_S&P_mc.csv`, which are included |
| Rights on the headlines | The headlines are third-party text collected from Google News in 2024; they are included only for research and educational reproduction of this project, and the rights stay with their publishers | Do not reuse the text beyond research and education |
| Stock prices | Not stored in the repository: they are downloaded from Yahoo Finance with `yfinance` at runtime | The download uses the last 365 days from the current date, so a new scraping run gives a different dataset from the one included |

## Repository layout

```
ml-news-sentiment-sp500/
├── README.md
├── CORRECTIONS.md                     # post-delivery corrections and their effect
├── requirements.txt
├── src/
│   ├── MLproject_final.ipynb          # Colab notebook (code, comments and saved outputs)
│   ├── completefile_S&P_bi.csv        # binary labelled dataset (News, Labels)
│   ├── completefile_S&P_mc.csv        # 3-class labelled dataset (News;Labels)
│   └── sp500_tickers.csv              # S&P 500 tickers used for the scraping
├── report/
│   └── MLproject_final.pdf            # PDF export of the notebook, as submitted
└── figures/
    ├── accuracy_by_model.png          # accuracy per model vs majority-class baseline
    ├── class_balance.png              # label counts of the two datasets
    ├── corpus_words.png               # document length and most frequent words
    ├── confusion_matrices.png         # validation confusion matrices
    ├── distilbert_training_curves.png # DistilBERT training vs validation curves
    └── deep_leaning_overfitting_binary.png   # original DistilBERT training log
```

The notebook is the submitted version with the post-delivery corrections listed above (each changed line is marked `Post-delivery correction`). Its outputs come from the original Colab session; the two relabelled classification reports are the only outputs edited.

## Authors

- Muzamil Babar
- Santo Mancuso
- Riccardo Scalia
- Ilaria Scotta

Group project for the *Machine Learning and Text Mining* course, Master in Quantitative Finance, POLIMI Graduate School of Management, a.y. 2023-2024 (June 2024).

# S&P 500 News Headlines Classifier

## Context

Group project for the *Machine Learning and Text Mining* course of the Master in Quantitative Finance, POLIMI Graduate School of Management, a.y. 2023-2024 (June 2024).
Done by Muzamil Babar, Santo Mancuso, Riccardo Scalia and Ilaria Scotta.

## Objective

Can the news headlines published about a company tell us whether its stock will go up or down? The project builds a text dataset of Google News headlines for the constituents of the S&P 500, labels each day of news with the direction of the stock price, and compares several text classifiers on it:

1. **Bag-of-words** models: Logistic Regression, L1-regularised Logistic Regression, linear SVM, XGBoost.
2. **Word embeddings** (GloVe, word2vec Google News) used as features for a Logistic Regression.
3. **Transformer**: fine-tuning of DistilBERT with `ktrain`.

The main task is **binary** (`positive` / `negative` price move). A **3-class** version with a `no_change` band was also prepared for the deep learning model.

## Pipeline

### 1. Data collection

- **Universe:** the S&P 500 constituents (ticker and company name) are read from the [Wikipedia list](https://en.wikipedia.org/wiki/List_of_S%26P_500_companies) with `pandas.read_html`. The tickers are also saved in `src/sp500_tickers.csv` (503 tickers).
- **Headlines:** for every ticker, the Google News RSS feed (`news.google.com/rss/search?q=<ticker>`) is parsed with BeautifulSoup. Title and publication date are extracted, and all the headlines of the same day are joined into one document. A 15 s pause between requests avoids being blocked. Google News only returns a limited window of recent articles per query, so the dataset is made large by querying the whole index rather than one company over a long period.
- **Prices:** one year of daily closing prices per ticker is downloaded from Yahoo Finance with `yfinance`.

### 2. Cleaning

Each headline document is cleaned to keep only the words that carry sentiment, not the company identity:

- remove the news source (`- Source |`) and any text in brackets;
- remove company names (full names and their significant single words, e.g. "Apple" and "Apple Inc.") and tickers;
- remove words containing digits, NLTK English stopwords and punctuation; convert to lower case.

### 3. Labelling

The cleaned news of a day is joined (inner join on the date) with the daily close-to-close price change of the same stock:

| Dataset | Rule | Labels |
|---|---|---|
| Binary (`treat_data_bi`) | sign of the close-to-close change | `positive`, `negative` |
| 3-class (`treat_data`) | move larger than ±0.5% of the close, otherwise a neutral band | `positive`, `negative`, `no_change` |

### 4. Models

| Family | Representation | Model | Settings |
|---|---|---|---|
| Linear | Bag-of-words (`CountVectorizer`, `min_df=3`, English stopwords) | Logistic Regression | `max_iter=10000` |
| Linear | Bag-of-words | Linear SVM | `SGDClassifier(loss='hinge', penalty='l2', alpha=1e-2)` |
| Linear | Bag-of-words | L1 Logistic Regression | `penalty='l1', solver='saga'` |
| Trees | Bag-of-words | XGBoost | `XGBClassifier(eval_metric='logloss')` |
| Embeddings | Mean of pretrained word vectors per headline | Logistic Regression | GloVe Wikipedia 50d, GloVe Twitter 50d, word2vec Google News 300d |
| Transformer | WordPiece tokens, `maxlen=500` | DistilBERT (`distilbert-base-uncased`) via `ktrain` | 1cycle policy, max lr 5e-5, batch size 6 |

The data is split 80/20 into train and test sets, and the training part is split again 80/20 into train and validation sets for model selection. The notebook also inspects the largest positive and negative Logistic Regression coefficients, the confusion matrices, and shows how the embedding vectors can be visualised in 3D with t-SNE and Plotly.

## How to run

The notebook was written for **Google Colab** (Python 3.10, T4 GPU). A GPU runtime is recommended for the DistilBERT part; the bag-of-words and embedding parts run on CPU.

1. Open `src/MLproject_final.ipynb` in Colab (or Jupyter) and make sure the working directory is `src/`, so that the CSV files are found. In Colab, upload `completefile_S&P_bi.csv` (and `completefile_S&P_mc.csv` if needed) to the session folder.
2. Run the import cells. Some packages are installed inside the notebook with `!pip` (`nltk`, `ktrain`, `sentence_transformers`, and `transformers==4.37.2`, which `ktrain` needed at the time). After the `transformers` upgrade Colab may ask to restart the runtime.
3. **Skip the scraping.** Downloading the headlines and prices for all the tickers took about **4 hours** (15 s pause per request). The two cells under *Downloading Data* run the download loop and write `finalDataframe.csv`; the submitted version of the loop is set to a single ticker as a quick test. You can skip these two cells and start from the section **Upload excel**, whose cell loads the final binary dataset:

   ```python
   visual_df = pd.read_csv('completefile_S&P_bi.csv', sep=',')
   data_x = visual_df["News"].tolist()
   data_y = visual_df["Labels"].tolist()
   ```

   All the following sections (bag-of-words models, embeddings, DistilBERT) use `data_x` and `data_y` from this cell.
4. The pretrained embeddings are downloaded at runtime with `gensim.downloader` (`glove-wiki-gigaword-50` about 66 MB, `glove-twitter-50` about 200 MB, `word2vec-google-news-300` about 1.7 GB). DistilBERT weights are downloaded from the Hugging Face Hub.
5. For the 3-class experiment, uncomment the *Multiclass classification* cell and load `completefile_S&P_mc.csv` instead of the binary file (this file is separated by `;`).

To run locally instead of Colab: `pip install -r requirements.txt`, then start Jupyter from `src/`. The package list in `requirements.txt` follows the 2024 Colab setup; only `transformers` is pinned, as in the notebook, and recent versions of TensorFlow/`ktrain` may need an older environment.

## Results

### Dataset

| Dataset | File | Documents | Class balance |
|---|---|---|---|
| Binary | `src/completefile_S&P_bi.csv` | 20,486 | 10,748 positive / 9,738 negative |
| 3-class | `src/completefile_S&P_mc.csv` | 6,176 | 2,302 positive / 2,052 negative / 1,822 no_change |

With the binary dataset the bag-of-words vocabulary has 5,078 words (`min_df=3`). Splits: 8,390 train / 2,098 validation / 4,098 test documents for the first models. The DistilBERT and embedding validation sets have 3,278 documents.

### Binary classification accuracy

Values are read from the saved notebook outputs (`src/MLproject_final.ipynb`, also in `report/MLproject_final.pdf`).

| Model | Features | Evaluation set | Accuracy |
|---|---|---|---|
| Logistic Regression | Bag-of-words | test | **0.538** (train 0.751) |
| Linear SVM (SGD, hinge) | Bag-of-words | validation | 0.536 |
| L1 Logistic Regression | Bag-of-words | validation | 0.530 |
| XGBoost | Bag-of-words | validation | 0.536 |
| Logistic Regression | word2vec Google News 300d (mean) | validation | 0.539 |
| DistilBERT (fine-tuned, `ktrain`) | Transformer | validation | **0.55** |

DistilBERT classification report on the validation set: precision 0.54 / 0.55, recall 0.41 / 0.67 for `negative` / `positive`, macro F1 0.54. With the 50-dimensional GloVe vectors the accuracy was about the same as bag-of-words.

### Overfitting of the transformer

![DistilBERT training log](figures/deep_leaning_overfitting_binary.png)

*Training log of a 10-epoch DistilBERT run on the binary dataset.* The training accuracy grows from 0.53 to 0.81 in six epochs, while the validation accuracy stays at 0.54-0.56 and the validation loss rises after epoch 2: the model memorises the headlines instead of finding a signal that generalises.

### Conclusion

All models, from a bag-of-words Logistic Regression to a fine-tuned transformer, reach **about 54-55% accuracy**, only slightly above the share of the majority class (52% `positive`). More data and more cleaning did not move this number. Daily headlines alone carry little predictive signal on the next price move: prices also depend on macroeconomic, sector and geopolitical news, the market may react before or several days after a headline, and a headline about a company is not necessarily good or bad news for its stock. The word coefficients still make sense in part (e.g. *gained*, *advances*, *rises*, *outperforms* on the positive side; *slides*, *sinks*, *disappoints*, *slips* on the negative side).

## Repository layout

```
ml-news-sentiment-sp500/
├── README.md
├── requirements.txt
├── src/
│   ├── MLproject_final.ipynb          Colab notebook (code, comments and saved outputs)
│   ├── completefile_S&P_bi.csv        binary labelled dataset (News, Labels)
│   ├── completefile_S&P_mc.csv        3-class labelled dataset (News;Labels)
│   └── sp500_tickers.csv              S&P 500 tickers used for the scraping
├── report/
│   └── MLproject_final.pdf            PDF export of the notebook, as submitted
└── figures/
    └── deep_leaning_overfitting_binary.png   DistilBERT training log
```

The notebook is kept exactly as it was submitted for the exam. Its outputs come from the original Colab session.

## Data and files not included

- The plagiarism-check (Turnitin) copy of the report and its submission receipt are not included.
- The intermediate file `finalDataframe.csv`, written by the scraping step, is not included. The final labelled datasets built from it (`completefile_S&P_bi.csv`, `completefile_S&P_mc.csv`) are.
- The headlines are third-party text collected from Google News in 2024. They are included only for research and educational reproduction of this project; the rights stay with their publishers.
- Stock prices are not stored in the repository: they are downloaded from Yahoo Finance with `yfinance` at runtime. Since the download uses the last 365 days from the current date, a new scraping run gives a different dataset from the one included.

## Authors

- Muzamil Babar
- Santo Mancuso
- Riccardo Scalia
- Ilaria Scotta

POLIMI Graduate School of Management, *Machine Learning and Text Mining*, a.y. 2023-2024.

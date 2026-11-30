# Post-delivery corrections

The project was submitted for the Machine Learning and Text Mining exam on 2 June 2024. The corrections below were made after delivery. The original version of every file is available at the git tag [`as-submitted`](https://github.com/orbitalfinance/quant_finance_projects/tree/as-submitted). The PDF in `report/` is unchanged and shows the notebook as it was submitted.

**None of the corrections changes an accuracy figure or a conclusion.** They fix a mislabelled output, a setting left over from testing and a mismatch between the text and the code.

## Summary

| # | File | Error | Correction | Effect on results |
|---|---|---|---|---|
| 1 | `src/MLproject_final.ipynb` (SVM and L1 Logistic Regression cells) | `classification_report` was given `target_names=['positive','negative']`, but scikit-learn orders string labels alphabetically (`negative`, `positive`), so the two rows of the report were swapped | Names passed in the sorted order; the two saved outputs relabelled accordingly | Per-class precision, recall and F1 of the two models now refer to the right class. Accuracy unchanged |
| 2 | `src/MLproject_final.ipynb` (*Downloading Data*) | A test line `tickers=["aapl"]` overwrote the list of S&P 500 tickers, so re-running the scraping cell would download only Apple and remove only the `aapl` ticker from the headlines | Test line disabled | None on the saved results (the included datasets come from the full run); a re-run now scrapes all tickers |
| 3 | `src/MLproject_final.ipynb` (bag-of-words text) | The text said words must appear in at least 6 documents, the code uses `min_df=3` | Text aligned with the code | None |

## 1. Swapped rows in two classification reports

scikit-learn sorts string labels before building the report, so the first row always refers to `negative`. The names passed to `target_names` must follow that order:

```python
# before
print(classification_report(valid_y, pred_y, target_names=['positive','negative']))
# after
print(classification_report(valid_y, pred_y, target_names=['negative','positive']))
```

The numbers in each row are unchanged; only the names attached to them were wrong. The XGBoost cell, which already used the encoder's sorted class names, confirms it: on the same validation split it reports 1,583 `negative` cases, the support that the L1 report had printed under `positive`.

**Linear SVM, validation set**

| Class | Precision | Recall | F1 | Support |
|---|---:|---:|---:|---:|
| `negative` (before: printed as `positive`) | 0.60 | 0.11 | 0.19 | 1,010 |
| `positive` (before: printed as `negative`) | 0.53 | 0.93 | 0.67 | 1,088 |

**Logistic Regression with L1 penalty, validation set**

| Class | Precision | Recall | F1 | Support |
|---|---:|---:|---:|---:|
| `negative` (before: printed as `positive`) | 0.52 | 0.41 | 0.46 | 1,583 |
| `positive` (before: printed as `negative`) | 0.54 | 0.64 | 0.59 | 1,695 |

With the correct labels the SVM result reads consistently with its confusion matrix and with the notebook's own comment: the model predicts `positive` most of the time (recall 0.93 on `positive`, 0.11 on `negative`).

The DistilBERT report is not affected: `ktrain` ignored the `class_names` argument and took the classes from the labels in sorted order, as its warning in the notebook says.

## 2. Scraping loop left on a single ticker

```python
# before
tickers=["aapl"]
# after
#tickers=["aapl"]  # Post-delivery correction: single-ticker test line disabled, ...
```

The list `tickers` is built a few cells earlier from the Wikipedia table of S&P 500 constituents. The test line replaced it with Apple only, both in the download loop and in `clean_news`, which uses the list to strip ticker symbols from the headlines. The datasets included in the repository were produced by the full run, so no result changes.

## 3. `min_df` in the text

The markdown cell before the bag-of-words vectorizer now says *at least 3 news*, matching `CountVectorizer(min_df=3, stop_words='english')`. The vocabulary of 5,078 words reported in the notebook comes from `min_df=3`.

## Errors in the report text

The PDF in `report/` is the notebook export as submitted, so it still shows the swapped rows of correction 1 (SVM and L1 Logistic Regression classification reports) and the *at least 6 news* sentence. The corrected values are the ones in the tables above.

## Not corrected

- **Chronological split.** Training, validation and test sets are drawn at random. A split by date would be the standard choice for financial data, because it prevents later headlines from being used to classify earlier ones. It cannot be applied after delivery: the saved datasets do not contain the dates, and Google News no longer serves the 2024 headlines needed to rebuild them. With accuracy already close to the majority-class baseline, the conclusion of the project would not change.
- **Training log figure.** `figures/deep_leaning_overfitting_binary.png` is a screenshot of a 10-epoch DistilBERT run, while the notebook's final code trains for 6 epochs. The figure is kept as an illustration of the overfitting and its caption says it shows a 10-epoch run.

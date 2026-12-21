# Industry Job Losses and Recovery After the Great Recession

How far did jobs fall in each U.S. industry during the 2007–09 recession, and how long did they take to come back? I answered that in R with monthly BLS payroll data for 15 industries plus the national total, 2006 to 2015.

**Data:** U.S. Bureau of Labor Statistics, Current Employment Statistics (CES). Monthly, seasonally adjusted employment by supersector, January 2006 – December 2015, in thousands of jobs. Public domain. Included as `bls_us_employment_2006_2015.csv`.
**Tools:** R (dplyr, tidyr, ggplot2, lm).

## Method

For each industry I find:
- **Peak:** the highest employment level before the recession ended (June 2009)
- **Trough:** the lowest level after that peak
- **Recovery:** the first month employment got back to the old peak

## Key findings

**1. Total payrolls lost 8.7 million jobs (6.3%) and took 76 months to get back to the January 2008 peak** (May 2014).

**2. The damage was concentrated in goods-producing industries.** Construction and durable goods manufacturing each lost over 2 million jobs and were still about 14% below their peaks at the end of 2015, more than six years after the recession officially ended.

| Industry | Peak-to-trough change | Jobs lost | Back to peak? | Dec 2015 vs. peak |
|---|---|---|---|---|
| Construction | −29.8% | 2.30M | No | −14.2% |
| Durable goods manufacturing | −22.6% | 2.04M | No | −14.2% |
| Nondurable goods manufacturing | −15.2% | 0.79M | No | −11.8% |
| Information | −13.8% | 0.42M | No | −9.6% |
| Professional & business services | −9.2% | 1.66M | Oct 2012 (58 months) | +10.2% |
| Financial activities | −8.6% | 0.72M | No | −2.5% |
| Retail trade | −8.0% | 1.24M | Apr 2015 (88 months) | +0.7% |
| Leisure & hospitality | −4.6% | 0.62M | Jan 2012 (49 months) | +13.7% |
| Government | −3.8% | 0.87M | No | −2.5% |
| Education & health services | no decline | none | n/a | +13.8% |
| **Total nonfarm** | **−6.3%** | **8.69M** | **May 2014 (76 months)** | **+3.4%** |

Full table for all 16 series: `output/recovery_by_industry.csv`.

![Peak to trough](fig1_peak_to_trough.png)

**3. Some industries had already peaked before the recession began.** Construction peaked in April 2006, a year and a half before the official start in December 2007, as the housing market turned. Government employment didn't peak until April 2009 and kept falling until 2014 as state and local budgets tightened after the stimulus ended.

**4. Education and health services never really declined.** It grew straight through the recession, and by 2015 it was almost 14% above its 2009 level.

![Indexed employment](fig2_indexed_employment.png)

**5. Deeper drops meant bigger gaps years later.** Regressing each industry's remaining gap to its peak, measured 36 months after its trough, on the size of its initial drop gives a slope of 0.83 (p < 0.001, R² = 0.63). Each extra percentage point lost at the trough was still about 0.8 points of missing jobs three years later. The main outlier is mining and logging, which bounced back quickly with the 2010–2014 oil and gas boom.

![Drop vs gap](fig3_drop_vs_gap.png)

## Limitations

- Supersector totals hide a lot of variation within industries (for example, residential vs. non-residential construction).
- The regression has only 15 data points and is descriptive. It does not establish why deeper drops recover more slowly.
- National data. Recovery varied a lot across states and counties.

## How to run

```r
install.packages(c("dplyr", "tidyr", "ggplot2", "readr"))
source("analysis.R")
```

---
*Jamie Li · Economics, University of Michigan · [LinkedIn](https://www.linkedin.com/in/jamieli1201)*

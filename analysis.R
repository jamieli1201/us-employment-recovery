# How Fast Did Each Industry Recover After the Great Recession?
# Author: Jamie Li
#
# Data: U.S. Bureau of Labor Statistics, Current Employment Statistics (CES).
# Monthly, seasonally adjusted employment for 22 supersectors, Jan 2006 - Dec 2015,
# in thousands of jobs. Public domain.
#
# For each industry: when did employment peak before the recession, how far did
# it fall, when did it bottom out, and how many months did it take to get back
# to the old peak (if it did at all by the end of 2015)?

suppressPackageStartupMessages({
  library(dplyr)
  library(tidyr)
  library(ggplot2)
  library(readr)
})

dir.create("output", showWarnings = FALSE)

raw <- read_csv("bls_us_employment_2006_2015.csv", show_col_types = FALSE)

labels <- c(
  nonfarm = "Total nonfarm",
  mining_and_logging = "Mining & logging",
  construction = "Construction",
  durable_goods = "Durable goods mfg",
  nondurable_goods = "Nondurable goods mfg",
  wholesale_trade = "Wholesale trade",
  retail_trade = "Retail trade",
  transportation_and_warehousing = "Transportation & warehousing",
  utilities = "Utilities",
  information = "Information",
  financial_activities = "Financial activities",
  professional_and_business_services = "Professional & business services",
  education_and_health_services = "Education & health services",
  leisure_and_hospitality = "Leisure & hospitality",
  other_services = "Other services",
  government = "Government"
)

emp <- raw %>%
  mutate(month = as.Date(month)) %>%
  select(month, all_of(names(labels))) %>%
  pivot_longer(-month, names_to = "series", values_to = "jobs") %>%
  mutate(industry = labels[series])

# ---------------------------------------------------------------------------
# Peak, trough, and recovery for each industry
#   Peak:   highest level from Jan 2006 to Jun 2009 (end of the NBER recession)
#   Trough: lowest level after the peak
#   Recovered: first month after the trough back at or above the peak
# ---------------------------------------------------------------------------
recovery <- emp %>%
  group_by(series, industry) %>%
  group_modify(function(d, key) {
    d <- arrange(d, month)
    pre <- filter(d, month <= as.Date("2009-06-01"))
    peak_row <- pre[which.max(pre$jobs), ]
    post <- filter(d, month > peak_row$month)
    trough_row <- post[which.min(post$jobs), ]
    back <- filter(d, month > trough_row$month, jobs >= peak_row$jobs)
    rec_month <- if (nrow(back) > 0) back$month[1] else as.Date(NA)
    tibble(
      peak_month   = peak_row$month,
      peak_jobs_k  = peak_row$jobs,
      trough_month = trough_row$month,
      trough_jobs_k = trough_row$jobs,
      pct_drop     = (trough_row$jobs / peak_row$jobs - 1),
      jobs_lost_k  = peak_row$jobs - trough_row$jobs,
      recovered_month = rec_month,
      months_peak_to_recovery = ifelse(is.na(rec_month), NA_real_,
        12 * (as.numeric(format(rec_month, "%Y")) - as.numeric(format(peak_row$month, "%Y"))) +
          (as.numeric(format(rec_month, "%m")) - as.numeric(format(peak_row$month, "%m")))),
      level_dec2015_vs_peak = tail(d$jobs, 1) / peak_row$jobs - 1
    )
  }) %>%
  ungroup() %>%
  arrange(pct_drop)

write_csv(recovery, "output/recovery_by_industry.csv")
print(recovery %>% select(industry, peak_month, trough_month, pct_drop,
                          jobs_lost_k, recovered_month, months_peak_to_recovery,
                          level_dec2015_vs_peak), n = Inf, width = Inf)

# ---------------------------------------------------------------------------
# Figure 1: peak-to-trough decline by industry
# ---------------------------------------------------------------------------
fig1_data <- recovery %>%
  filter(series != "nonfarm") %>%
  mutate(status = ifelse(is.na(recovered_month), "Not back to peak by Dec 2015",
                         "Back to peak by Dec 2015"))

p1 <- ggplot(fig1_data, aes(x = reorder(industry, -pct_drop), y = pct_drop, fill = status)) +
  geom_col(width = 0.7) +
  coord_flip() +
  scale_y_continuous(labels = scales::percent_format(accuracy = 1),
                     expand = expansion(mult = c(0.05, 0.02))) +
  scale_fill_manual(values = c("Back to peak by Dec 2015" = "#2F5D8A",
                               "Not back to peak by Dec 2015" = "#C0392B")) +
  labs(title = "Peak-to-trough job losses by industry, Great Recession",
       subtitle = "Share of pre-recession peak employment lost (BLS CES, seasonally adjusted)",
       x = NULL, y = "Change from peak to trough", fill = NULL) +
  theme_minimal(base_size = 12) +
  theme(legend.position = "bottom")
ggsave("fig1_peak_to_trough.png", p1, width = 8, height = 5.5, dpi = 150)

# ---------------------------------------------------------------------------
# Figure 2: employment indexed to each industry's own pre-recession peak
# ---------------------------------------------------------------------------
highlight <- c("construction", "durable_goods", "financial_activities",
               "professional_and_business_services", "education_and_health_services",
               "leisure_and_hospitality")

indexed <- emp %>%
  filter(series %in% c(highlight, "nonfarm")) %>%
  left_join(select(recovery, series, peak_jobs_k), by = "series") %>%
  mutate(index = 100 * jobs / peak_jobs_k)

p2 <- ggplot(indexed, aes(x = month, y = index, colour = industry)) +
  annotate("rect", xmin = as.Date("2007-12-01"), xmax = as.Date("2009-06-01"),
           ymin = -Inf, ymax = Inf, alpha = 0.12, fill = "grey40") +
  geom_hline(yintercept = 100, linetype = "dashed", colour = "grey50") +
  geom_line(linewidth = 0.9) +
  scale_colour_manual(values = c("Total nonfarm" = "black",
                                 "Construction" = "#C0392B",
                                 "Durable goods mfg" = "#E67E22",
                                 "Financial activities" = "#8E44AD",
                                 "Professional & business services" = "#2F5D8A",
                                 "Education & health services" = "#27AE60",
                                 "Leisure & hospitality" = "#16A085")) +
  labs(title = "Employment relative to each industry's pre-recession peak",
       subtitle = "Peak = 100. Shaded area: NBER recession (Dec 2007 - Jun 2009).",
       x = NULL, y = "Index (peak = 100)", colour = NULL) +
  theme_minimal(base_size = 12) +
  theme(legend.position = "right")
ggsave("fig2_indexed_employment.png", p2, width = 9, height = 5, dpi = 150)

# ---------------------------------------------------------------------------
# Figure 3 + simple regression: were deeper drops followed by slower recoveries?
# Uses the share of the peak still missing 36 months after the trough.
# ---------------------------------------------------------------------------
gap36 <- emp %>%
  left_join(select(recovery, series, peak_jobs_k, trough_month, pct_drop), by = "series") %>%
  group_by(series, industry, pct_drop) %>%
  summarise(level_36m = jobs[which.min(abs(as.numeric(month - (trough_month + 36 * 30.4))))],
            peak = first(peak_jobs_k), .groups = "drop") %>%
  mutate(gap_36m = level_36m / peak - 1) %>%
  filter(series != "nonfarm")

fit <- lm(gap_36m ~ pct_drop, data = gap36)
print(summary(fit))
write_csv(gap36, "output/gap_36_months_after_trough.csv")
sink("output/regression_gap_on_drop.txt"); print(summary(fit)); sink()

p3 <- ggplot(gap36, aes(x = pct_drop, y = gap_36m)) +
  geom_hline(yintercept = 0, colour = "grey60") +
  geom_smooth(method = "lm", formula = y ~ x, se = TRUE,
              colour = "#2F5D8A", fill = "#2F5D8A", alpha = 0.15) +
  geom_point(size = 2.5, colour = "#2F5D8A") +
  geom_text(aes(label = industry), size = 2.8, vjust = -0.8, colour = "grey30",
            check_overlap = TRUE) +
  scale_x_continuous(labels = scales::percent_format(accuracy = 1),
                     expand = expansion(mult = c(0.05, 0.12))) +
  scale_y_continuous(labels = scales::percent_format(accuracy = 1)) +
  labs(title = "Deeper drops, bigger gaps three years later",
       subtitle = sprintf("Slope = %.2f, R-squared = %.2f (15 industries)",
                          coef(fit)[2], summary(fit)$r.squared),
       x = "Peak-to-trough change", y = "Gap to peak, 36 months after trough") +
  theme_minimal(base_size = 12)
ggsave("fig3_drop_vs_gap.png", p3, width = 8, height = 5, dpi = 150)

cat("Done.\n")

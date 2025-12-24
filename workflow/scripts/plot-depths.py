import sys
sys.stderr = open(snakemake.log[0], "w")
# use agg backend for matplotlib, not require X server
import matplotlib
matplotlib.use("agg")
import matplotlib.pyplot as plt
import pandas as pd
import numpy as np
import seaborn as sns


calls = pd.read_table(snakemake.input[0], header=[0, 1])
samples = [name for name in calls.columns.levels[0] if name != "VARIANT"]
sample_info = calls.loc[:, samples].stack([0, 1]).unstack().reset_index(1, drop=False)
sample_info = sample_info.rename({"level_1": "sample"}, axis=1)

sample_info = sample_info[sample_info["DP"] > 0]
sample_info["freq"] = sample_info["AD"] / sample_info["DP"]
sample_info.index = np.arange(sample_info.shape[0])

# 定义函数识别离群点（基于IQR方法）
def get_outliers(df, group_col, value_col):
    outliers = []
    for sample, group in df.groupby(group_col):
        q1 = group[value_col].quantile(0.25)
        q3 = group[value_col].quantile(0.75)
        iqr = q3 - q1
        lower_bound = q1 - 1.5 * iqr
        upper_bound = q3 + 1.5 * iqr
        sample_outliers = group[(group[value_col] < lower_bound) | (group[value_col] > upper_bound)]
        outliers.append(sample_outliers)
    return pd.concat(outliers) if outliers else pd.DataFrame(columns=df.columns)

# 获取离群点
freq_outliers = get_outliers(sample_info, "sample", "freq")
depth_outliers = get_outliers(sample_info, "sample", "DP")

plt.figure(figsize=(10, 6))
# 绘制violin图，不显示内部点
ax = sns.violinplot(x="sample", y="freq", data=sample_info, inner=None, cut=0, color="lightgray")
# 只在violin图上叠加离群点
if not freq_outliers.empty:
    sns.stripplot(x="sample", y="freq", data=freq_outliers, color="red", jitter=True, size=4, ax=ax)
plt.ylabel("allele frequency")
plt.xticks(rotation="vertical")
plt.title("Allele Frequency Distribution with Outliers")
plt.tight_layout()
plt.savefig(snakemake.output.freqs)

plt.figure(figsize=(10, 6))
ax = sns.violinplot(x="sample", y="DP", data=sample_info, inner=None, cut=0, color="lightgray")
if not depth_outliers.empty:
    sns.stripplot(x="sample", y="DP", data=depth_outliers, color="red", jitter=True, size=4, ax=ax)
plt.ylabel("read depth")
plt.xticks(rotation="vertical")
plt.title("Read Depth Distribution with Outliers")
plt.tight_layout()
plt.savefig(snakemake.output.depths)
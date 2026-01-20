rule fastqc:
    input:
        unpack(get_fastq),
    output:
        html="results/qc/fastqc/{sample}-{unit}.html",
        zip="results/qc/fastqc/{sample}-{unit}.zip",
    log:
        "logs/fastqc/{sample}-{unit}.log",
    resources:
        mem_mb=lambda w: get_mem_mb("fastqc", 1024)
    wrapper:
        "https://gitee.com/zhuakexi/snakemake-wrappers/raw/v1.31.1/bio/fastqc"


rule samtools_stats:
    input:
        "results/recal/{sample}-{unit}.bam",
    output:
        "results/qc/samtools-stats/{sample}-{unit}.txt",
    log:
        "logs/samtools-stats/{sample}-{unit}.log",
    resources:
        mem_mb=lambda w: get_mem_mb("samtools_stats", 1024)
    wrapper:
        "https://gitee.com/zhuakexi/snakemake-wrappers/raw/v1.31.1/bio/samtools/stats"


rule multiqc:
    input:
        expand(
            [
                "results/qc/samtools-stats/{u.sample}-{u.unit}.txt",
                "results/qc/fastqc/{u.sample}-{u.unit}.zip",
                "results/qc/dedup/{u.sample}-{u.unit}.metrics.txt",
            ],
            u=units.itertuples(),
        ),
    output:
        report(
            "results/qc/multiqc.html",
            caption="../report/multiqc.rst",
            category="Quality control",
        ),
    log:
        "logs/multiqc.log",
    resources:
        mem_mb=lambda w: get_mem_mb("multiqc", 2048)
    wrapper:
        "https://gitee.com/zhuakexi/snakemake-wrappers/raw/v8.1.1/bio/multiqc"

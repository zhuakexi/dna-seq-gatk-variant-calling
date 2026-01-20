rule trim_reads_se:
    input:
        unpack(get_fastq),
    output:
        temp("results/trimmed/{sample}-{unit}.fastq.gz"),
    params:
        **config["params"]["trimmomatic"]["se"],
        extra="",
    log:
        "logs/trimmomatic/{sample}-{unit}.log",
    resources:
        mem_mb=lambda w: get_mem_mb("trim_reads_se", 1024),
    wrapper:
        "https://gitee.com/zhuakexi/snakemake-wrappers/raw/v1.31.1/bio/trimmomatic/se"


rule trim_reads_pe:
    input:
        unpack(get_fastq),
    output:
        r1=temp("results/trimmed/{sample}-{unit}.1.fastq.gz"),
        r2=temp("results/trimmed/{sample}-{unit}.2.fastq.gz"),
        r1_unpaired=temp("results/trimmed/{sample}-{unit}.1.unpaired.fastq.gz"),
        r2_unpaired=temp("results/trimmed/{sample}-{unit}.2.unpaired.fastq.gz"),
        trimlog="results/trimmed/{sample}-{unit}.trimlog.txt",
    params:
        **config["params"]["trimmomatic"]["pe"],
        extra=lambda w, output: "-trimlog {}".format(output.trimlog),
    log:
        "logs/trimmomatic/{sample}-{unit}.log",
    resources:
        mem_mb=lambda w: get_mem_mb("trim_reads_pe", 1024),
    wrapper:
        "https://gitee.com/zhuakexi/snakemake-wrappers/raw/v1.31.1/bio/trimmomatic/pe"


rule map_reads:
    input:
        reads=get_trimmed_reads,
        idx=lambda w: [
            f"{config.get('resources_dir', 'resources')}/genome.fasta.amb",
            f"{config.get('resources_dir', 'resources')}/genome.fasta.ann",
            f"{config.get('resources_dir', 'resources')}/genome.fasta.bwt",
            f"{config.get('resources_dir', 'resources')}/genome.fasta.pac",
            f"{config.get('resources_dir', 'resources')}/genome.fasta.sa"
        ],
    output:
        temp("results/mapped/{sample}-{unit}.sorted.bam"),
    log:
        "logs/bwa_mem/{sample}-{unit}.log",
    params:
        # check https://snakemake-wrappers.readthedocs.io/en/stable/wrappers/bio/bwa/mem.html
        index=lambda w: f"{config.get('resources_dir', 'resources')}/genome.fasta",
        extra=get_read_group,
        sorting="samtools",
        sort_order="coordinate",
    resources:
        mem_mb=lambda w: get_mem_mb("map_reads", 8192),
    threads: 8
    wrapper:
        "https://gitee.com/zhuakexi/snakemake-wrappers/raw/v1.31.1/bio/bwa/mem"


rule mark_duplicates:
    input:
        bams="results/mapped/{sample}-{unit}.sorted.bam",
    output:
        bam=temp("results/dedup/{sample}-{unit}.bam"),
        metrics="results/qc/dedup/{sample}-{unit}.metrics.txt",
    log:
        "logs/picard/dedup/{sample}-{unit}.log",
    params:
        extra=f'--VALIDATION_STRINGENCY LENIENT --ASSUME_SORT_ORDER coordinate {config["params"]["picard"]["MarkDuplicates"]}',
    resources:
        mem_mb=lambda w: get_mem_mb("mark_duplicates", 8192),
    wrapper:
        "https://gitee.com/zhuakexi/snakemake-wrappers/raw/v1.31.1/bio/picard/markduplicates"


rule recalibrate_base_qualities:
    input:
        bam=get_recal_input(),
        bai=get_recal_input(bai=True),
        ref=lambda w: f"{config.get('resources_dir', 'resources')}/genome.fasta",
        dict=lambda w: f"{config.get('resources_dir', 'resources')}/genome.dict",
        known=lambda w: f"{config.get('resources_dir', 'resources')}/variation.noiupac.vcf.gz",
        known_idx=lambda w: f"{config.get('resources_dir', 'resources')}/variation.noiupac.vcf.gz.tbi",
    output:
        recal_table="results/recal/{sample}-{unit}.grp",
    log:
        "logs/gatk/bqsr/{sample}-{unit}.log",
    params:
        extra=get_regions_param() + config["params"]["gatk"]["BaseRecalibrator"],
    resources:
        mem_mb=lambda w: get_mem_mb("recalibrate_base_qualities", 4096),
    wrapper:
        "https://gitee.com/zhuakexi/snakemake-wrappers/raw/v1.31.1/bio/gatk/baserecalibrator"


rule apply_base_quality_recalibration:
    input:
        bam=get_recal_input(),
        bai=get_recal_input(bai=True),
        ref=lambda w: f"{config.get('resources_dir', 'resources')}/genome.fasta",
        dict=lambda w: f"{config.get('resources_dir', 'resources')}/genome.dict",
        recal_table="results/recal/{sample}-{unit}.grp",
    output:
        bam="results/recal/{sample}-{unit}.bam",
    log:
        "logs/gatk/apply-bqsr/{sample}-{unit}.log",
    params:
        extra=get_regions_param(),
    resources:
        mem_mb=lambda w: get_mem_mb("apply_base_quality_recalibration", 4096),
    wrapper:
        "https://gitee.com/zhuakexi/snakemake-wrappers/raw/v1.31.1/bio/gatk/applybqsr"


rule samtools_index:
    input:
        "{prefix}.bam",
    output:
        "{prefix}.bam.bai",
    log:
        "logs/samtools/index/{prefix}.log",
    resources:
        mem_mb=lambda w: get_mem_mb("samtools_index", 1024),
    wrapper:
        "https://gitee.com/zhuakexi/snakemake-wrappers/raw/v1.31.1/bio/samtools/index"

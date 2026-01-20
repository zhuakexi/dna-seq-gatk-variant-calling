if "restrict-regions" in config["processing"]:

    rule compose_regions:
        input:
            config["processing"]["restrict-regions"],
        output:
            "results/called/{contig}.regions.bed",
        conda:
            "../envs/bedops.yaml"
        resources:
            mem_mb=lambda w: get_mem_mb("compose_regions", 1024)
        shell:
            "bedextract {wildcards.contig} {input} > {output}"

#"https://gitee.com/zhuakexi/snakemake-wrappers/raw/v7.6.0/bio/gatk/haplotypecaller"
rule call_variants:
    input:
        bam=get_sample_bams,
        ref=lambda w: f"{config.get('resources_dir', 'resources')}/genome.fasta",
        idx=lambda w: f"{config.get('resources_dir', 'resources')}/genome.dict",
        known=lambda w: f"{config.get('resources_dir', 'resources')}/variation.noiupac.vcf.gz",
        tbi=lambda w: f"{config.get('resources_dir', 'resources')}/variation.noiupac.vcf.gz.tbi",
        regions=(
            "results/called/{contig}.regions.bed"
            if config["processing"].get("restrict-regions")
            else []
        ),
    output:
        gvcf="results/called/{sample}.{contig}.g.vcf.gz"
    log:
        "logs/gatk/haplotypecaller/{sample}.{contig}.log",
    params:
        extra=get_call_variants_params
    resources:
        mem_mb=lambda w: get_mem_mb("call_variants", 8192)
    threads: 12
    envmodules:
        "OMP_NUM_THREADS={threads}",
        "OMP_THREAD_LIMIT={threads}",
        "OMP_DYNAMIC=FALSE"
    wrapper:
        "file:///share/home/ychi/dev/dna-seq-gatk-variant-calling/wrappers/haplotypcaller"


rule combine_calls:
    input:
        ref=lambda w: f"{config.get('resources_dir', 'resources')}/genome.fasta",
        gvcfs=expand(
            "results/called/{sample}.{{contig}}.g.vcf.gz", sample=samples.index
        ),
    output:
        gvcf="results/called/all.{contig}.g.vcf.gz",
    log:
        "logs/gatk/combinegvcfs.{contig}.log",
    resources:
        mem_mb=lambda w: get_mem_mb("combine_calls", 4096)
    wrapper:
        "https://gitee.com/zhuakexi/snakemake-wrappers/raw/v1.31.1/bio/gatk/combinegvcfs"


rule genotype_variants:
    input:
        ref=lambda w: f"{config.get('resources_dir', 'resources')}/genome.fasta",
        gvcf="results/called/all.{contig}.g.vcf.gz",
    output:
        vcf=temp("results/genotyped/all.{contig}.vcf.gz"),
    params:
        extra=config["params"]["gatk"]["GenotypeGVCFs"],
    log:
        "logs/gatk/genotypegvcfs.{contig}.log",
    resources:
        mem_mb=lambda w: get_mem_mb("genotype_variants", 4096)
    wrapper:
        "https://gitee.com/zhuakexi/snakemake-wrappers/raw/v1.31.1/bio/gatk/genotypegvcfs"


rule merge_variants:
    input:
        vcfs=lambda w: expand(
            "results/genotyped/all.{contig}.vcf.gz", contig=get_contigs()
        ),
    output:
        vcf="results/genotyped/all.vcf.gz",
    log:
        "logs/picard/merge-genotyped.log",
    resources:
        mem_mb=lambda w: get_mem_mb("merge_variants", 2048)
    wrapper:
        "https://gitee.com/zhuakexi/snakemake-wrappers/raw/v1.31.1/bio/picard/mergevcfs"

# Reference preparation rules for DNA-Seq GATK variant calling pipeline
# Called by rule prepare_ref in Snakefile
localrules: get_genome, genome_faidx, genome_dict, get_known_variation, tabix_known_variants, get_vep_cache, get_vep_plugins
rule get_genome:
    output:
        #"resources/genome.fasta",
        config.get("resources_dir", "resources") + "/genome.fasta",
    log:
        "logs/get-genome.log",
    params:
        species=config["ref"]["species"],
        datatype="dna",
        build=config["ref"]["build"],
        release=config["ref"]["release"]
    wrapper:
        "https://gitee.com/zhuakexi/snakemake-wrappers/raw/v1.31.1/bio/reference/ensembl-sequence"


checkpoint genome_faidx:
    input:
        config.get("resources_dir", "resources") + "/genome.fasta",
    output:
        config.get("resources_dir", "resources") + "/genome.fasta.fai",
    log:
        "logs/genome-faidx.log",
    wrapper:
        "https://gitee.com/zhuakexi/snakemake-wrappers/raw/v1.31.1/bio/samtools/faidx"


rule genome_dict:
    input:
        config.get("resources_dir", "resources") + "/genome.fasta",
    output:
        config.get("resources_dir", "resources") + "/genome.dict",
    log:
        "logs/samtools/create_dict.log",
    conda:
        "../envs/samtools.yaml"
    shell:
        "samtools dict {input} > {output} 2> {log} "


rule get_known_variation:
    input:
        # use fai to annotate contig lengths for GATK BQSR
        fai=config.get("resources_dir", "resources") + "/genome.fasta.fai",
    output:
        vcf=config.get("resources_dir", "resources") + "/variation.vcf.gz",
    log:
        "logs/get-known-variants.log",
    params:
        species=config["ref"]["species"],
        build=config["ref"]["build"],
        release=config["ref"]["release"],
        type="all"
    wrapper:
        "https://gitee.com/zhuakexi/snakemake-wrappers/raw/v7.5.0/bio/reference/ensembl-variation"


rule remove_iupac_codes:
    input:
        config.get("resources_dir", "resources") + "/variation.vcf.gz",
    output:
        config.get("resources_dir", "resources") + "/variation.noiupac.vcf.gz",
    log:
        "logs/fix-iupac-alleles.log",
    conda:
        "../envs/rbt.yaml"
    shell:
        "rbt vcf-fix-iupac-alleles < {input} | bcftools view -Oz > {output}"


rule tabix_known_variants:
    input:
        config.get("resources_dir", "resources") + "/variation.noiupac.vcf.gz",
    output:
        config.get("resources_dir", "resources") + "/variation.noiupac.vcf.gz.tbi",
    log:
        "logs/tabix/variation.log",
    params:
        "-p vcf",
    wrapper:
        "https://gitee.com/zhuakexi/snakemake-wrappers/raw/v1.31.1/bio/tabix/index"


rule bwa_index:
    input:
        config.get("resources_dir", "resources") + "/genome.fasta",
    output:
        idx=multiext(config.get("resources_dir", "resources") + "/genome.fasta", ".amb", ".ann", ".bwt", ".pac", ".sa"),
    log:
        "logs/bwa_index.log",
    resources:
        mem_per_cpu=10000,
    wrapper:
        "https://gitee.com/zhuakexi/snakemake-wrappers/raw/v1.31.1/bio/bwa/index"


rule get_vep_cache:
    output:
        directory(config.get("resources_dir", "resources") + "/vep/cache"),
    params:
        species=config["ref"]["species"],
        build=config["ref"]["build"],
        release=config["ref"]["release"],
    log:
        "logs/vep/cache.log",
    wrapper:
        "https://gitee.com/zhuakexi/snakemake-wrappers/raw/v1.31.1/bio/vep/cache"


rule get_vep_plugins:
    output:
        directory(config.get("resources_dir", "resources") + "/vep/plugins"),
    log:
        "logs/vep/plugins.log",
    params:
        release=config["ref"]["release"],
    wrapper:
        "https://gitee.com/zhuakexi/snakemake-wrappers/raw/v1.31.1/bio/vep/plugins"

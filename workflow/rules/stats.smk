rule vcf_to_tsv:
    input:
        "results/annotated/all.vcf.gz",
    output:
        report(
            "results/tables/calls.tsv.gz",
            caption="../report/calls.rst",
            category="Calls",
        ),
    log:
        "logs/vcf-to-tsv.log",
    resources:
        mem_mb=lambda w: get_mem_mb("vcf_to_tsv", 2048)
    conda:
        "../envs/rbt.yaml"
    shell:
        "(bcftools view --apply-filters PASS --output-type u {input} | "
        "rbt vcf-to-txt -g --fmt DP AD --info ANN | "
        "gzip > {output}) 2> {log}"


rule plot_stats:
    input:
        "results/tables/calls.tsv.gz",
    output:
        depths=report(
            "results/plots/depths.svg", caption="../report/depths.rst", category="Plots"
        ),
        freqs=report(
            "results/plots/allele-freqs.svg",
            caption="../report/freqs.rst",
            category="Plots",
        ),
    log:
        "logs/plot-stats.log",
    resources:
        mem_mb=lambda w: get_mem_mb("plot_stats", 1024)
    conda:
        "../envs/stats.yaml"
    script:
        "../scripts/plot-depths.py"

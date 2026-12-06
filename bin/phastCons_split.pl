#!/usr/bin/perl
use strict;
use warnings;
use Getopt::Long;

=head1 Name

	phastCons_split

=head1 Description


	This script is used to cut phastCons data (Wig or bigWig format) from
	a single file into the data for each chromosomes.

	The input is the phastCons data file downloaded from UCSC Genome Browser,
	and the input file format is detected automatically based on the suffix
	of file name. If it is of bigWig format, it will be converted to Wig
	format during the running of this script, by invoking the bigWigToWig
	function from the UCSC Genome Browser utilities. For more details about
	the downloading and installation of UCSC utilities, please refer to the
	webpage: https://hgdownload.cse.ucsc.edu/admin/exe/.

	The output is a directory containing the splitted data for each chromosome. 

	By using the splitted files, the memory usage for downstream analysis
	can be remarkably reduced.

=head1 Usage

	phastCons_split [options] phastCons_file

	Input file:

	phastCons_file  The phastCons file download from UCSC Genome Browser. It
	                can be either wig or bigWig format, with the format detected
	                automatically according the file suffix.

	Options:

	--outdir        The output directory of the splitted phastCons files. Default:
	                phastCons_file.cut. The directory will be created if not exists.

	--help          Output help information to screen

=head1 Example

	# for human, output to defaulted directory: phastCons_hg38.wig.cut

	phastCons_split phastCons_hg38.wig

	# for human, output to user-specified directory: phastCons.hg38
	
	phastCons_split --outdir phastCons.hg38 phastCons_hg38.wig
	
	# for mouse, output to defaulted directory

	phastCons_split phastCons_mm10.wig

	# for pig, output to defaulted directory

	phastCons_split phastCons_sscrofa11.wig

=head1 Version

	Author: Ming-an Sun (mingansun@gmail.com)

	v0.1, Ming-an Sun, Nov 1, 2017

	v1.0, Ming-an Sun, Nov 18, 2026

=cut

## Get options
my $outdir;
my $help;

GetOptions(
	"outdir:s"	=> \$outdir,
	"help"		=> \$help
);

die `pod2text $0` if (@ARGV != 1 || $help);

my $wig_file = shift;

##### detect input file format
my $filetype;
if($wig_file =~ /.bigwig$/i || $wig_file =~ /.bw$/i){
	$filetype = "bw";
	warn "$wig_file\: determined as bigWig format.\n";
}
elsif($wig_file =~ /.wig$/i){
	$filetype = "wig";
	warn "$wig_file\: determined as Wig format.\n";
}
else{
	warn "$wig_file\: filetype cannot be determined.\n";
	exit(1);
}
#warn "\n";

##### if input is of bigWig format, convert it to Wig format

## check if bigWigToWig is available
if($filetype eq 'bw'){
    my $tmp = `which bigWigToWig`;
    unless($tmp =~ /^\//){
        warn "bigWigToWig is not detected. It is contained in UCSC utilities.\n";
		warn "Please download and install UCSC utilities following the webpage:\n";
		warn "https://hgdownload.cse.ucsc.edu/admin/exe\n";
        exit(1);
    }
	else{
		warn "bigWigToWig detected.\n";
	}
}
warn "\n";

## make converted file name
my $conv_file = $wig_file;
$conv_file =~ s/\.[a-zA-z]*$//;
$conv_file .= ".wig";

## make conversion by invoking bigWigToWig
if($filetype eq "bw"){
	warn "Convert $wig_file to Wig format.\n";
	`bigWigToWig $wig_file $conv_file`;
	warn "Converted file generated: $conv_file\.\n\n";
}


##### output the data of each chromosome into specified directory

## check outdir
if($outdir){
	warn "Output directory specified as: $outdir\n";
}
else{
	$outdir = "$wig_file\.cut";
	warn "Output directory as defaulted: $outdir\n";
}

## make output directory
$outdir =~ s/\/$//;
mkdir $outdir unless -e $outdir;
warn "Create output directory: $outdir\n\n";

## output splitted data files
my $chr = '';
my $infile = $filetype eq "wig" ? $wig_file : $conv_file;

warn "Parse the data from $infile ...\n";
open(WIG, $infile)||die"Cannot read $infile\n";
while(my $ln = <WIG>){
	# detect and parse each data block
    if($ln =~ /^fixedStep/){
		# detect chromosome name
        if($ln =~ /chrom\=(\S+)/){
            my $this_chr = $1;
            if($chr ne $this_chr){
				# close file handle after finishing last chromosome
                if($chr ne ''){
                    close OUT;
                }
                $chr = $this_chr;
                warn "Writting to $outdir/$chr\n";
				# open file handler for a new chromosome
                open(OUT, ">$outdir/$chr")||die"Cannot write to $outdir/$chr.\n";
            }
        }
		# alert about incorrect lines
        else{
            warn "Cannot determined chr: $ln";
        }
    }
	# output the data for specified chromosome
    print OUT $ln;
}

## close file handlers for the input and output file
close WIG;
close OUT;

##### Job finished.
warn "Done.\n\n";

__END__


fixedStep chrom=chr1 start=10918 step=1 span=1
0.252
0.25
0.248
0.246
0.244
0.241
0.239
0.236
0.233

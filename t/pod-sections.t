#!perl
use strict;
use warnings;
use Test::More;
use FindBin;
use File::Spec;
use lib "$FindBin::Bin/lib";
use PodliteRun qw(run_perl);

unless ( $ENV{RELEASE_TESTING} ) {
    plan( skip_all => "Author tests not required for installation" );
}

my $file = File::Spec->catfile( $FindBin::Bin, File::Spec->updir, 'lib', 'Podlite.pm' );
open my $fh, '<:encoding(UTF-8)', $file or die "Cannot read $file: $!";
my $pod = do { local $/; <$fh> };
close $fh;
$pod =~ s/\A.*?^__END__\n//ms;

# Text of a section up to the next heading of the same or a higher level...
sub section {
    my ($title) = @_;
    $pod =~ /^=head(\d) \Q$title\E\n/m or return '';
    my ( $level, $rest ) = ( $1, substr( $pod, $+[0] ) );
    $rest =~ s/^=head[1-$level] .*//ms;
    return $rest;
}

sub covers {
    my ( $title, @words ) = @_;
    my $text = section($title);
    ok( index( $text, $_ ) >= 0, "$title mentions $_" ) for @words;
}

covers( 'SYNOPSIS',    '=begin data', '<DATA>' );
covers( 'DESCRIPTION', 'no Podlite;', '__END__', 'main::DATA', '=data-table', 'compile-time error' );

covers( 'General syntactic structure', 'first non-blank character', 'indented directive', 'whitespace',
    '=set', '=include', '=boundary' );

covers( 'Standard configuration options', 'available
on demand', 'lower-level content', ':masked', 'GE<lt>E<gt>' );

covers( 'Block types', '=data-table', ':src', 'recovery', 'no longer a block' );

covers( 'Markup codes', 'GE<lt>E<gt>', 'WE<lt>E<gt>', 'AE<lt>E<gt>', ':download', ':new :title' );

covers( 'Version 2.0 Features', '=boundary', '=set', '=data-table', 'header=present', 'directive', 'Introduced in 1.0' );

covers( 'EXAMPLES', '=set', 'data-table :src', 'header=present' );

# Every example runs through the filter...
{
    my $examples = section('EXAMPLES');
    my @parts = split /^=head2 (.*)\n/m, $examples;
    shift @parts;
    while ( my ( $title, $body ) = splice @parts, 0, 2 ) {
        my $code = join '', map { s/^    //r } grep { /^    / || /^\s*$/ } split /^/, $body;
        $code = "use Podlite;\n$code" unless $code =~ /^use Podlite;/m;
        my $run = run_perl($code);
        ok( $run->{exit} == 0 && $run->{stderr} eq '', "example runs: $title" ) or diag( $run->{stderr} );
    }
}

done_testing();

use strict;
use warnings;
use Test::More;
use FindBin qw($Bin);
use lib "$Bin/../lib";
use AbmRubric qw(CRITERIA weighted_score parse_candidates score_all low_lines layers parse_layers);

my @c = CRITERIA();
is(scalar @c, 6, 'six criteria');
my $w = 0; $w += $_->{weight} for @c;
is($w, 100, 'weights add to 100');
is($c[0]{weight}, 25, 'named proof carries the largest weight');

is(weighted_score(proof => 10, breadth => 10, who => 10, build => 10, speed => 10, terms => 10), '10.0', 'all tens');
is(weighted_score(proof => 0, breadth => 0, who => 0, build => 0, speed => 0, terms => 0), '0.0', 'all zeros');
is(weighted_score(proof => 10, breadth => 10, who => 8, build => 10, speed => 10, terms => 10), '9.7', 'one eight');
is(weighted_score(proof => 8, breadth => 8, who => 4, build => 4, speed => 4, terms => 4), '5.8', 'mixed low');
eval { weighted_score(proof => 10) };
like($@, qr/missing score/, 'a missing criterion is an error');

my @rows = parse_candidates(do { open my $f, '<', "$Bin/../examples/candidates.csv" or die; local $/; <$f> });
is(scalar @rows, 3, 'three candidates');
is($rows[0]{scores}{proof}, 10, 'level revenue is 10');
is($rows[1]{scores}{speed}, 7, 'level weeks is 7');
is($rows[2]{scores}{terms}, 4, 'level none is 4');
is($rows[1]{scores}{breadth}, 8, 'a plain number passes through');

my @ranked = score_all(@rows);
is($ranked[0]{name}, 'Candidate One (made-up)', 'best first');
is($ranked[0]{score}, '9.8', 'candidate one scores 9.8');
is($ranked[2]{name}, 'Candidate Three (made-up)', 'worst last');
my @asks = low_lines($ranked[2]);
is(scalar @asks, 4, 'four low lines become four questions');
is(scalar(low_lines($ranked[0])), 0, 'no low lines for the best');

eval { parse_candidates("x,11,1,1,1,1,1") };
like($@, qr/not a score/, 'score above 10 rejected');
eval { parse_candidates("x,badlevel,1,1,1,1,1") };
like($@, qr/names|outcome|revenue/, 'unknown level lists the valid ones');
eval { parse_candidates("x,1,1") };
like($@, qr/six columns/, 'short row rejected');
is(scalar(parse_candidates("name,proof,breadth,who,build,speed,terms\n")), 0, 'header only is empty');

my @l = layers(targets => 200, reached => 150, rising => 40, meetings => 10, pipeline => 4);
is($l[0]{pct}, '75.0', 'reach share');
is($l[1]{pct}, '20.0', 'engagement share');
is($l[3]{count}, 4, 'pipeline count');
eval { layers(targets => 0, reached => 0, rising => 0, meetings => 0, pipeline => 0) };
like($@, qr/more than 0/, 'zero targets rejected');
eval { layers(targets => 10, reached => 11, rising => 0, meetings => 0, pipeline => 0) };
like($@, qr/more than targets/, 'more reached than targets rejected');
eval { layers(targets => 10, reached => 'x', rising => 0, meetings => 0, pipeline => 0) };
like($@, qr/whole number/, 'non-number rejected');
my %p = parse_layers('--targets', 5, '--reached', 3);
is($p{reached}, 3, 'arguments parsed');

done_testing;

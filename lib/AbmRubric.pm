package AbmRubric;
use strict;
use warnings;
use Text::ParseWords qw(parse_line);
use Exporter 'import';
our @EXPORT_OK = qw(CRITERIA weighted_score parse_candidates score_all low_lines layers parse_layers);

# The six weighted criteria of the ABM agency guide: key, label, weight (percent) and the named levels it lists.
our @CRITERIA = (
    { key => 'proof',   label => 'Named proof',          weight => 25,
      levels => { revenue => 10, outcome => 8, names => 6 },
      ask => 'Which named client does the ABM result belong to, and is it revenue or pipeline?' },
    { key => 'breadth', label => 'Breadth of the system', weight => 20, levels => {},
      ask => 'Do account selection, contact data, paid reach, direct outreach and account-level reporting all work from the same target list?' },
    { key => 'who',     label => 'Who does the work',    weight => 15,
      levels => { named => 10, structure => 8, none => 4 },
      ask => 'Who runs the account, and how senior are they? Get the names.' },
    { key => 'build',   label => 'Build capability',     weight => 15,
      levels => { own => 10, platform => 6, none => 4 },
      ask => 'Does it build its own list, scoring or data tooling, or only set up a platform?' },
    { key => 'speed',   label => 'Speed',                weight => 15,
      levels => { week => 10, weeks => 7, none => 4 },
      ask => 'When are the first target accounts reached?' },
    { key => 'terms',   label => 'Terms clarity',        weight => 10,
      levels => { nomin => 10, stated => 7, none => 4 },
      ask => 'Can you start without a minimum term, and what is the retainer?' },
);

sub CRITERIA { return @CRITERIA }

# Score for one cell: a number 0-10, or one of the named levels for that criterion.
sub cell_value {
    my ($c, $v, $where) = @_;
    $v =~ s/^\s+|\s+$//g;
    return $v + 0 if $v =~ /^\d+(?:\.\d+)?$/ && $v <= 10;
    return $c->{levels}{lc $v} if exists $c->{levels}{lc $v};
    my @known = sort keys %{ $c->{levels} };
    die "$where: '$v' is not a score from 0 to 10"
        . (@known ? " or one of: @known" : '') . "\n";
}

# Weighted score out of 10, one decimal, from a hash of criterion key => score.
sub weighted_score {
    my (%s) = @_;
    my $total = 0;
    for my $c (@CRITERIA) {
        die "missing score for $c->{key}\n" unless defined $s{ $c->{key} };
        $total += $s{ $c->{key} } * $c->{weight} / 100;
    }
    return sprintf('%.1f', $total + 1e-9);
}

# CSV: name,proof,breadth,who,build,speed,terms
sub parse_candidates {
    my ($text) = @_;
    my @out;
    my $n = 0;
    for my $line (split /\r?\n/, $text) {
        $n++;
        next if $line =~ /^\s*$/;
        my @f = parse_line(',', 0, $line);
        next if $n == 1 && lc($f[0] // '') eq 'name';
        die "row $n: expected name plus six columns\n" unless @f == 7;
        my %row = (name => $f[0], scores => {});
        for my $i (0 .. $#CRITERIA) {
            my $c = $CRITERIA[$i];
            $row{scores}{ $c->{key} } = cell_value($c, $f[ $i + 1 ], "row $n $c->{key}");
        }
        push @out, \%row;
    }
    return @out;
}

# All candidates, best first (ties keep input order).
sub score_all {
    my @rows = @_;
    for my $r (@rows) { $r->{score} = weighted_score(%{ $r->{scores} }) }
    my $i = 0;
    $_->{order} = $i++ for @rows;
    return sort { $b->{score} <=> $a->{score} || $a->{order} <=> $b->{order} } @rows;
}

# An unpublished answer scores lower: each line at 4 or below is a question for the first call.
sub low_lines {
    my ($row) = @_;
    return map { $_->{ask} } grep { $row->{scores}{ $_->{key} } <= 4 } @CRITERIA;
}

# The four layers of an ABM report, read account by account.
sub layers {
    my (%n) = @_;
    for my $k (qw(targets reached rising meetings pipeline)) {
        die "missing $k\n" unless defined $n{$k};
        die "$k must be a whole number of at least 0\n" unless $n{$k} =~ /^\d+$/;
    }
    die "targets must be more than 0\n" if $n{targets} == 0;
    for my $k (qw(reached rising meetings pipeline)) {
        die "$k cannot be more than targets\n" if $n{$k} > $n{targets};
    }
    my @rows = (
        [ 'Reach',         'target accounts that saw an ad or a message', $n{reached} ],
        [ 'Engagement',    'accounts with rising engagement',             $n{rising} ],
        [ 'Conversations', 'accounts with a meeting or reply',            $n{meetings} ],
        [ 'Pipeline',      'accounts with an opportunity',                $n{pipeline} ],
    );
    return map { +{ layer => $_->[0], what => $_->[1], count => $_->[2],
                    pct => sprintf('%.1f', 100 * $_->[2] / $n{targets}) } } @rows;
}

sub parse_layers {
    my (@args) = @_;
    my %n;
    while (@args) {
        my $k = shift @args;
        die "unexpected argument $k\n" unless $k =~ s/^--//;
        die "--$k needs a value\n" unless @args;
        $n{$k} = shift @args;
    }
    return %n;
}

1;

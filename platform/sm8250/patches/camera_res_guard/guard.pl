#!/usr/bin/perl
# guard.pl <smali> <default WxH>: in the resolution class, make the int lookup return the string lookup of the
# default size when the id is -1, instead of throwing. Exit 0 and print the string lookup's name, else exit 2..6.
use strict; use warnings;
my ($f, $def) = @ARGV;
open my $h, '<', $f or exit 2; local $/; my $s = <$h>; close $h;
my ($cls) = $s =~ /^\.class [^\n]*?(L[^;\s]+;)$/m or exit 3;
my $msg = 'const-string v1, "getResolution : argument is invalid - "';
my @ms = $s =~ /(^\.method public static (\w+)\((I|Ljava\/lang\/String;)\)\Q$cls\E\n.*?^\.end method\n)/msg;
my (%byarg, $n);
for (my $i = 0; $i < @ms; $i += 3) { next unless index($ms[$i], $msg) >= 0; $byarg{$ms[$i+2]}{$ms[$i+1]} = $ms[$i]; }
exit 4 unless keys %{$byarg{'I'} // {}} == 1 && keys %{$byarg{'Ljava/lang/String;'} // {}} == 1;
my ($jn) = keys %{$byarg{'I'}}; my ($kn) = keys %{$byarg{'Ljava/lang/String;'}};
my $j = $byarg{'I'}{$jn};
exit 5 unless $j =~ /^    \.(?:registers 3|locals 2)$/m && index($j, 'minsos_camera_res_guard') < 0;
my $g = "\n    # minsos_camera_res_guard (I-126)\n    const/4 v1, -0x1\n\n    if-ne p0, v1, :minsos_res_throw\n\n"
      . "    const-string v1, \"$def\"\n\n    invoke-static {v1}, $cls->$kn(Ljava/lang/String;)$cls\n\n"
      . "    move-result-object v0\n\n    return-object v0\n\n    :minsos_res_throw\n";
(my $j2 = $j) =~ s/^(    :cond_\w+\n)(    new-instance v0, Ljava\/lang\/IllegalArgumentException;\n)/$1$g$2/m;
$n = ($j2 ne $j);
exit 6 unless $n && ($j2 =~ s/minsos_res_throw/x/gr) ne $j2;
$s =~ s/\Q$j\E/$j2/ or exit 6;
open $h, '>', $f or exit 2; print $h $s; close $h;
print "$jn $kn\n"; exit 0;

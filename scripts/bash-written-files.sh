#!/bin/bash
# Reads a shell command on stdin and prints, one per line, each file it writes: the target of a
# `>`, `>>` or `>|` redirect (heredocs included), the files given to `tee`, and the files edited in
# place by `sed -i` or `perl -i`. Pattern matching, not a shell parser: it errs towards finding
# no write, so a read-only command is never reported.
# Known gaps, not reported: writes by cp, mv, install, awk, dd, `python -c`, and a tee or sed run
# through xargs.
perl -0777 -ne '
  my $command = $_;
  # A heredoc body is data, not commands: keep its opening line, drop the body up to its closing
  # line. A here-string (`<<<`) has no body, and a `<<` with no closing line (a shift) is no heredoc.
  $command =~ s/((?<!<)<<(?!<)-?[ \t]*([\x27"]?)(\w+)\2[^\n]*)\n.*?\n[ \t]*\3[ \t]*(?=\n|$)/$1/gs;

  # Quoted text cannot hold an operator, so flatten it: its separators become "_" and its quotes
  # go. A path in quotes keeps its extension, and a `>` inside a grep pattern stops looking like one.
  $command =~ s{\x27([^\x27]*)\x27|"((?:[^"\\]|\\.)*)"}{
    my $text = defined $1 ? $1 : $2;
    $text =~ s/[\s<>|;&()]/_/g;
    $text;
  }ge;

  my @files;
  # Split into simple commands; the pipe in a `>|` redirect is not a separator.
  for my $segment (split /\|\||&&|[;\n]|(?<!>)\|/, $command) {
    # Redirects: `2>&1`, `>&2` and `>(...)` target no file.
    while ($segment =~ /(?:\d|&)?>>?\|?[ \t]*([^\s&(][^\s]*)/g) { push @files, $1 }
    $segment =~ s/(?:\d|&)?(?:>>?\|?|<)[ \t]*\S*//g;

    my @words = grep { length } split /\s+/, $segment;
    # Skip variable assignments, and sudo with its options (-u, -g and the like take a value).
    while (@words) {
      if ($words[0] =~ /^\w+=/) { shift @words; next }
      last unless $words[0] eq "sudo";
      shift @words;
      while (@words && $words[0] =~ /^-/) {
        my $option = shift @words;
        shift @words if $option =~ /^-[ugCDhprtUT]$/;
      }
    }
    next unless @words;
    my $program = shift @words;

    if ($program eq "tee") {
      push @files, grep { !/^-/ } @words;
    } elsif ($program eq "sed" || $program eq "perl") {
      my $in_place = $program eq "sed" ? qr/^(?:-[a-zA-Z]*i|--in-place)/ : qr/^-[a-zA-Z]*i/;
      next unless grep { $_ =~ $in_place } @words;
      # The script is the word after -e or -f, or else the first word that is not an option.
      # Letters after an -i are its backup suffix, so `-ie` is in place with suffix "e".
      my ($has_script_option, @operands) = (0);
      for (my $index = 0; $index < @words; $index++) {
        my $word = $words[$index];
        if ($word =~ /^-[a-hj-zA-Z]*[ef]$/) { $has_script_option = 1; $index++; next }
        next if $word =~ /^-/;
        push @operands, $word;
      }
      shift @operands unless $has_script_option;
      push @files, @operands;
    }
  }
  print "$_\n" for @files;
'

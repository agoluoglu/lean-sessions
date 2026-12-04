#!/bin/bash
# Reads a shell command on stdin and prints, one per line, each file it writes: the target of a
# `>`, `>>` or `>|` redirect (heredocs included), the files given to `tee`, the files edited in
# place by `sed -i` or `perl -i`, and the destination of `cp`, `mv` or `install`; inside a
# `bash -c`, `sh -c` or `zsh -c` string too. Pattern matching, not a shell parser: it errs
# towards finding no write, so a read-only command is never reported. The gate it feeds nudges a
# cooperative agent; it is not a security boundary.
# Known gaps, not reported: writes by awk, dd, `python -c`, eval, patch or git apply; a tee or
# sed run through xargs; a file name with escaped spaces or a trailing `)` or `;`; a `..` that
# climbs out of an exempt path; `cp -- …`; an `sh -c` run through ssh or docker exec; `$'…'`
# quoting.
perl -0777 -ne '
# Drops what comes before the program: variable assignments, and env or sudo with their options
# (sudo -u, -g and the like take a value).
sub skip_command_prefix {
  my ($words) = @_;
  while (@$words) {
    if ($words->[0] =~ /^\w+=/) { shift @$words; next }
    if ($words->[0] =~ m{(?:^|/)env$}) { shift @$words; shift @$words while @$words && $words->[0] =~ /^-/; next }
    last unless $words->[0] eq "sudo";
    shift @$words;
    while (@$words && $words->[0] =~ /^-/) {
      my $option = shift @$words;
      shift @$words if $option =~ /^-[ugCDhprtUT]$/;
    }
  }
}

sub find_writes {
  my ($command) = @_;
  my @files;
  # A heredoc body is data, not commands: keep its opening line, drop the body up to its closing
  # line. A here-string (`<<<`) has no body, and a `<<` with no closing line (a shift) is no heredoc.
  $command =~ s/((?<!<)<<(?!<)-?[ \t]*([\x27"]?)(\w+)\2[^\n]*)\n.*?\n[ \t]*\3[ \t]*(?=\n|$)/$1/gs;

  # Consume quoted text left to right in one pass: each quoted string becomes a placeholder, so
  # nothing inside quotes is read as a command or an operator.
  my @quoted;
  $command =~ s{\x27([^\x27]*)\x27|"((?:[^"\\]|\\.)*)"}{
    push @quoted, defined $1 ? $1 : $2 =~ s/\\(["\\\$`])/$1/gr;
    "\x01$#quoted\x01";
  }ge;

  # Split into simple commands; the pipe in a `>|` redirect is not a separator.
  for my $segment (split /\|\||&&|[;\n]|(?<!>)\|/, $command) {
    # A shell started with -c where a command starts runs its string as commands: search it.
    my @command_words = grep { length } split /\s+/, $segment;
    skip_command_prefix(\@command_words);
    if (@command_words && $command_words[0] =~ m{^(?:\S*/)?(?:ba|z|da|k)?sh$}) {
      for my $index (1 .. $#command_words - 1) {
        next unless $command_words[$index] =~ /^-[a-zA-Z]*c$/;
        push @files, find_writes($quoted[$1]) if $command_words[$index + 1] =~ /^\x01(\d+)\x01$/;
        last;
      }
    }

    # Elsewhere quoted text is flattened: its separators become "_" and its quotes go, so a path in
    # quotes keeps its extension and a `>` inside a grep pattern stops looking like a redirect.
    $segment =~ s{\x01(\d+)\x01}{$quoted[$1] =~ s/[\s<>|;&()]/_/gr}ge;

    # Redirects: `2>&1`, `>&2` and `>(...)` target no file.
    while ($segment =~ /(?:\d|&)?>>?\|?[ \t]*([^\s&(][^\s]*)/g) { push @files, $1 }
    $segment =~ s/(?:\d|&)?(?:>>?\|?|<)[ \t]*\S*//g;

    my @words = grep { length } split /\s+/, $segment;
    skip_command_prefix(\@words);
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
    } elsif ($program =~ /^(?:cp|mv|install)$/) {
      # The destination is the last operand, or the directory after -t; a file copied into a
      # directory keeps its name there.
      my ($directory, @sources);
      for (my $index = 0; $index < @words; $index++) {
        my $word = $words[$index];
        if ($word eq "-t") { $directory = $words[++$index]; next }
        if ($word =~ /^--target-directory=(.+)/) { $directory = $1; next }
        if ($program eq "install" && $word =~ /^-[mogS]$/) { $index++; next }
        next if $word =~ /^-/;
        push @sources, $word;
      }
      if (!defined $directory) {
        next if @sources < 2;
        my $destination = pop @sources;
        if ($destination !~ m{/$}) {
          push @files, $destination;
          # A destination with no extension may be a directory the files land in.
          next if $destination =~ m{\.[^/]*$};
        }
        $directory = $destination;
      }
      next unless defined $directory;
      $directory =~ s{/+$}{};
      push @files, map { "$directory/" . (s{.*/}{}r) } @sources;
    }
  }
  return @files;
}
print "$_\n" for find_writes($_);
'

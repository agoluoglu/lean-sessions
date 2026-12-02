#!/bin/bash
# Prints the line number of the last load of skill $2 in transcript $1, or 0 when it never loaded.
# A load is the model's Skill call, a typed slash command, or a preload from an agent's `skills:`
# frontmatter (recorded as the command name without its slash); a skill named in prose is none.
# A command record starts a JSON string, `":"<command-message>`: the same text quoted inside a
# tool result has its quotes escaped, so grepping a transcript does not count as loading.
# perl, because macOS grep takes about four times as long on a transcript of a few hundred MB.
transcript="$1"
skill="$2"
[ -f "$transcript" ] || { echo 0; exit 0; }
line=$(perl -ne '
  BEGIN { @loads = splice(@ARGV, 0, 3) }
  for my $load (@loads) { if (index($_, $load) >= 0) { $last = $.; last } }
  END { print($last // 0) }
' "\"name\":\"Skill\",\"input\":{\"skill\":\"${skill}\"" \
  "\":\"<command-message>${skill}</command-message>\\n<command-name>/${skill}</command-name>" \
  "\":\"<command-message>${skill}</command-message>\\n<command-name>${skill}</command-name>" \
  "$transcript")
echo "${line:-0}"

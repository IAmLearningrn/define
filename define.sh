#!/usr/bin/env bash
set -euo pipefail
BASE_URL="https://api.dictionaryapi.dev/api/v2/entries/en/"
WORD=""

have(){
  command -v -- "$1" >/dev/null 2>&1
}

jq_out(){
  local u="$1"
  curl -fsSL --connect-timeout 3 --max-time 10 "$u" | jq -r '
.[0] as $w |
"Word: \($w.word)\t\($w.phonetic // "")",
(
  $w.meanings[]
  | "-\(.partOfSpeech | ascii_upcase): \(.definitions[0].definition)"
),
"Examples:",
(
  $w.meanings[]
  | .definitions[]
  | select(.example != null)
  | "- " + .example
)
'
}

main(){
  local w="$1"
  jsonq="${BASE_URL}${w,,}"

  curl -sS --connect-timeout 3 --max-time 8 "$jsonq" >/dev/null || {
  echo "Network/API unreachable">&2; exit 7;}

  if ! have jq ;then
    echo "no jq">&2; exit 1
  elif ! have curl ;then
    echo "no curl">&2; exit 1
  fi

  jsonq="${BASE_URL}${w,,}"
  if ! jq_out "$jsonq"; then
    echo "no result found" ; exit 2 ;
  fi
}

WORDS=()
while (($#));do
  case "$1" in
    -c|-C|--clear) clear ; shift ;;
    *) WORDS+=("$1") ; shift ;;
  esac
done

while [[ -z "$WORDS[@]" ]]; do
  echo "no input">&2
  read -p "Word: " WORD && main "$WORD"
done

for WORD in ${WORDS[@]};do
  main "$WORD"
  echo -e "\n ------------- \n"
done

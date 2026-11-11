#!/usr/bin/env bash
# Uso:
#
#    chmod +x push_chunks.sh
#    ./push_chunks.sh <remote> <branch>          # default: bloques de 50000
#    ./push_chunks.sh xpe android17-6.18 25000   # si prefieres bloques más chicos

set -euo pipefail

REMOTE="${1:-origin}"
BRANCH="${2:-$(git rev-parse --abbrev-ref HEAD)}"
STEP="${3:-50000}"

# Lista de commits de más viejo a más nuevo
mapfile -t COMMITS < <(git rev-list --first-parent --reverse "$BRANCH")
TOTAL="${#COMMITS[@]}"
echo "Total first-parent commits en $BRANCH: $TOTAL"

idx=0
step="$STEP"
while (( idx < TOTAL )); do
    next=$(( idx + step - 1 ))
    (( next >= TOTAL )) && next=$(( TOTAL - 1 ))
    sha="${COMMITS[$next]}"
    echo "==> Pushing [$((idx+1))..$((next+1))/$TOTAL] $sha"
    if git push "$REMOTE" "${sha}:refs/heads/${BRANCH}"; then
        idx=$(( next + 1 ))
        step="$STEP"
    else
        if (( step <= 100 )); then
            echo "Falló incluso con step=$step en $sha" >&2
            exit 1
        fi
        step=$(( step / 2 ))
        echo "Reintentando con bloque más chico: step=$step"
        sleep 2
    fi
done

echo "Listo: $BRANCH completamente en $REMOTE."

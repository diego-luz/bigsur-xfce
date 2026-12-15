#!/usr/bin/env bash
# Um dock do Plank por tela ligada.
#
# O Plank poe cada dock em uma tela so. O dock1 fica na principal; cada tela a
# mais ganha o seu (dock2, dock3...), que nasce como copia do dock1 e depois
# pode ser mudado a parte. Roda a cada entrada na sessao porque um dock preso a
# uma tela desligada vai para a principal, por cima do dock1.
#
#   d3bian-docks               ajusta os docks as telas de agora
#   d3bian-docks iniciar       espera o Xfce arrumar as telas, ajusta e abre o Plank
set -u

esquema="net.launchpad.plank.dock.settings"
caminho="/net/launchpad/plank/docks"
pasta="$HOME/.config/plank"

# Nomes das telas ligadas, menos a principal. Telas espelhadas ficam na mesma
# posicao e contam como uma so.
outras_telas(){
  xrandr --listmonitors 2>/dev/null | awk '
    NR > 1 {
      pos = $3; sub(/^[^+-]*/, "", pos)
      n++; nome[n] = $NF; lugar[n] = pos
      if ($2 ~ /\*/) principal = n
    }
    END {
      if (!principal) principal = 1
      visto[lugar[principal]] = 1
      for (i = 1; i <= n; i++) if (!visto[lugar[i]]++) print nome[i]
    }'
}

ajustar(){
  command -v gsettings >/dev/null && command -v xrandr >/dev/null || return 0
  local lista="'dock1'" n=1 tela dock chave valor
  while IFS= read -r tela; do
    [ -n "$tela" ] || continue
    n=$((n+1)); dock="dock$n"
    if [ ! -d "$pasta/$dock/launchers" ] && [ -d "$pasta/dock1/launchers" ]; then
      mkdir -p "$pasta/$dock"
      cp -a "$pasta/dock1/launchers" "$pasta/$dock/"
      for chave in $(gsettings list-keys "$esquema:$caminho/dock1/"); do
        valor="$(gsettings get "$esquema:$caminho/dock1/" "$chave")"
        gsettings set "$esquema:$caminho/$dock/" "$chave" "$valor"
      done
    fi
    gsettings set "$esquema:$caminho/$dock/" monitor "'$tela'"
    lista="$lista, '$dock'"
  done < <(outras_telas)
  gsettings set net.launchpad.plank enabled-docks "[$lista]"
  echo "docks: $(echo "$lista" | tr -d "'")"
}

case "${1:-}" in
  "") ajustar ;;
  iniciar) sleep 3; ajustar; exec plank ;;
  *) sed -n '2,10p' "$0" | sed 's/^# \{0,1\}//' ;;
esac

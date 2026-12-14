#!/bin/sh
# Mesa digitalizadora Wacom Intuos S: prende a caneta a um monitor (abaixo) e
# configura os botões. Roda no login (xinitrc); rode de novo se ligar a mesa
# ou trocar de monitor depois. Sem a mesa conectada, não faz nada.
STYLUS="Wacom Intuos S Pen stylus"
PAD="Wacom Intuos S Pad pad"

xsetwacom list devices 2>/dev/null | grep -q "$STYLUS" || exit 0

# Monitor: o primeiro que não for tela de notebook (eDP/LVDS/DSI), como era
# com o HDMI-A-0 fixo; sem monitor externo, o principal (o eDP sozinho, ou o
# monitor do PC de mesa).
monitores=$(xrandr --listmonitors | awk 'NR > 1 { print $2, $NF }')
saida=$(echo "$monitores" | awk '$2 !~ /^(eDP|LVDS|DSI)/ { print $2; exit }')
[ -n "$saida" ] || saida=$(echo "$monitores" | awk '$1 ~ /\*/ { print $2; exit }')
[ -n "$saida" ] || saida=$(echo "$monitores" | awk 'NR == 1 { print $2 }')

xsetwacom set "$STYLUS" MapToOutput "$saida"
xsetwacom set "$STYLUS" Area 0 0 15200 8550
xsetwacom set "$PAD" Button 1 "key ctrl z"
xsetwacom set "$PAD" Button 2 "key ctrl shift z"
xsetwacom set "$PAD" Button 3 "key e"
xsetwacom set "$PAD" Button 8 "key ctrl s"

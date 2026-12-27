cat > ~/nemu_installer.sh <<'FIN'
#!/usr/bin/env bash
echo "=== 1. Installation des dépendances (mot de passe demandé) ==="
sudo apt update
sudo apt install -y build-essential pkg-config libsdl2-dev libsdl2-ttf-dev zenity xdg-utils nasm gdb

echo "=== 2. Lanceur NEMU cliquable ==="
mkdir -p ~/.local/bin ~/.local/share/applications ~/.local/share/icons ~/.config/nemu ~/nemu-logs
CFG=~/.config/nemu/config
[ -f "$CFG" ] || printf 'MODE=graphique\nTRACE_CPU=non\nTRACE_DISQUE=non\nECHELLE=2\n' > "$CFG"

cat > ~/.local/bin/nemu-lanceur <<'L'
#!/usr/bin/env bash
CFG=~/.config/nemu/config; NEMU=~/nemu-src/nemu/nemu
if [ "$1" = "--config" ]; then
  R=$(zenity --forms --title="NEMU — Configuration" --text="Réglages de NEMU" \
      --add-combo="Mode" --combo-values="graphique|sans fenêtre" \
      --add-combo="Trace CPU" --combo-values="non|oui" \
      --add-combo="Trace disque (INT 13)" --combo-values="non|oui" \
      --add-combo="Taille fenêtre" --combo-values="2|1|3" --separator="|") || exit 0
  IFS="|" read -r M T D E <<< "$R"
  printf 'MODE=%s\nTRACE_CPU=%s\nTRACE_DISQUE=%s\nECHELLE=%s\n' "${M:-graphique}" "${T:-non}" "${D:-non}" "${E:-2}" > "$CFG"
  zenity --info --text="Configuration enregistrée." ; exit 0
fi
. "$CFG"
ISO="$1"
[ -z "$ISO" ] && ISO=$(zenity --file-selection --title="NEMU — choisir une ISO" --file-filter="Images disque | *.iso *.ISO *.img") 
[ -z "$ISO" ] && exit 0
OPT=(); [ "$MODE" = "sans fenêtre" ] && OPT+=(--nogui); [ "$TRACE_CPU" = oui ] && OPT+=(--trace)
[ "$TRACE_DISQUE" = oui ] && export NEMU_TRACE13=1
export NEMU_SCALE="$ECHELLE"
LOG=~/nemu-logs/lancement-$(date +%Y%m%d-%H%M%S).log
"$NEMU" "$ISO" "${OPT[@]}" > "$LOG" 2>&1; RC=$?
[ $RC -ne 0 ] && zenity --error --width=600 --title="NEMU s'est arrêté (code $RC)" --text="$(tail -15 "$LOG" | cut -c1-150)"
L
chmod +x ~/.local/bin/nemu-lanceur

cat > ~/.local/share/icons/nemu.svg <<'S'
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64"><rect width="64" height="64" rx="12" fill="#1b1f3b"/>
<rect x="10" y="12" width="44" height="30" rx="3" fill="#2ee6a8"/><rect x="14" y="16" width="36" height="22" fill="#0b0d1a"/>
<text x="32" y="33" font-family="monospace" font-size="13" font-weight="bold" fill="#2ee6a8" text-anchor="middle">NEMU</text>
<rect x="22" y="46" width="20" height="5" rx="2" fill="#2ee6a8"/></svg>
S

cat > ~/.local/share/applications/nemu.desktop <<D
[Desktop Entry]
Type=Application
Name=NEMU
Comment=Émulateur x86 — démarrer une ISO
Exec=$HOME/.local/bin/nemu-lanceur %f
Icon=$HOME/.local/share/icons/nemu.svg
Terminal=false
Categories=System;Emulator;
MimeType=application/x-iso9660-image;application/x-cd-image;
Actions=Config;
[Desktop Action Config]
Name=Configuration
Exec=$HOME/.local/bin/nemu-lanceur --config
D
update-desktop-database ~/.local/share/applications 2>/dev/null
xdg-mime default nemu.desktop application/x-iso9660-image
xdg-mime default nemu.desktop application/x-cd-image
echo "  OK : NEMU est dans le menu, et un double-clic sur une .iso l'ouvre dans NEMU"

echo "=== 3. Code d'affichage pour la réparation de la police ==="
cd ~/nemu-src/nemu
O=~/nemu-logs/pour_reparer_affichage.txt
{ echo "### main.c lignes 1-150"; sed -n '1,150p' main.c
  echo; echo "### cpu.h / *.h : registres et mémoire"; grep -n -E 'struct|u16 (cs|ds|es)|mem\[|extern|vbe|SCALE|SDL_' *.h | head -60
  echo; echo "### vbe / framebuffer"; grep -n -E 'vbe_mode_cur|0xFD000000|0xB8000|vga_mode|text_putc' *.c | head -40
} > "$O"
echo "  Fichier prêt : $O ($(wc -l < "$O") lignes)"
read -rp "Entrée pour fermer..."
FIN
bash ~/nemu_installer.sh

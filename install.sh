#!/usr/bin/env bash
# Instala o ambiente (dwm, dmenu, st, slock, dwmblocks + scripts e configs)
# num Arch Linux. O mesmo repositório serve ao notebook e ao PC de mesa.
#
# uso: ./install.sh                  tudo: pacotes, compilar, links
#      ./install.sh --apps           também instala packages-apps.txt (aplicativos)
#      ./install.sh --extras         também instala packages-extras.txt
#      ./install.sh --sem-pacotes    pula o pacman
#      ./install.sh --so-links       só cria os links das configs e scripts
#      ./install.sh --maquina notebook|desktop
#                                    força a máquina (o padrão vem do hostname)
#
# Arquivos que já existirem no lugar de um link são renomeados para
# <nome>.bak-<data>, nunca apagados.
set -euo pipefail

DOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
STAMP="$(date +%Y%m%d-%H%M%S)"
PROGRAMAS=(my-dwm dmenu st slock dwmblocks)

# hostname -> máquina. Para uma máquina nova, acrescente aqui ou use --maquina.
declare -A MAQUINAS=(
    [ArchLenovo]=notebook
    [ArchDeskLucas]=desktop
)

pacotes=1 compilar=1 extras=0 apps=0 maquina=""
while (( $# )); do
    case "$1" in
        --apps)         apps=1 ;;
        --extras)       extras=1 ;;
        --sem-pacotes)  pacotes=0 ;;
        --so-links)     pacotes=0; compilar=0 ;;
        --maquina=*)    maquina="${1#*=}" ;;
        --maquina)      shift; maquina="${1:-}" ;;
        -h|--help)      sed -n '2,14p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
        *) echo "Opção desconhecida: $1 (use --help)"; exit 1 ;;
    esac
    shift
done

passo() { printf '\n\033[1;33m==> %s\033[0m\n' "$*"; }
aviso() { printf '\033[1;31m!!  %s\033[0m\n' "$*"; }

# link <origem no repositório> <destino em $HOME>
link() {
    local src="$1" dst="$2"
    mkdir -p "$(dirname "$dst")"
    if [ -L "$dst" ] && [ "$(readlink -f "$dst")" = "$(readlink -f "$src")" ]; then
        echo "   ok      $dst"
        return
    fi
    if [ -e "$dst" ] || [ -L "$dst" ]; then
        mv "$dst" "$dst.bak-$STAMP"
        echo "   backup  $dst -> $dst.bak-$STAMP"
    fi
    ln -s "$src" "$dst"
    echo "   link    $dst -> $src"
}

# ---------------------------------------------------------------- máquina
host="$(cat /etc/hostname 2>/dev/null || uname -n)"
host="${host%%$'\n'*}"
[ -n "$maquina" ] || maquina="${MAQUINAS[$host]:-}"
case "$maquina" in
    notebook|desktop) ;;
    "") aviso "Hostname \"$host\" desconhecido: use --maquina notebook|desktop"
        aviso "(ou acrescente o hostname em MAQUINAS, no começo do install.sh)"
        exit 1 ;;
    *)  aviso "Máquina inválida: \"$maquina\" (use notebook ou desktop)"; exit 1 ;;
esac
passo "Máquina: $maquina (hostname $host)"

# Listas de pacotes: vários por linha, # é comentário.
# lista     <arquivo>  pacotes dos repositórios oficiais
# lista_aur <arquivo>  pacotes das linhas que começam com "aur:"
lista() {
    sed 's/#.*//' "$1" | grep -v '^\s*aur:' | tr -s ' \t' '\n' | grep -v '^$' || true
}
lista_aur() {
    sed 's/#.*//' "$1" | sed -n 's/^\s*aur://p' | tr -s ' \t' '\n' | grep -v '^$' || true
}

# Instala com o pacman só o que existe nos repositórios. Um pacote que sumiu
# (como o python-pywal) vira um aviso, em vez de cancelar a instalação toda.
instalar_pacman() {
    local ok=() faltando=() p
    for p in $(lista "$1"); do
        if pacman -Si "$p" >/dev/null 2>&1 || pacman -Sg "$p" >/dev/null 2>&1; then
            ok+=("$p")
        else
            faltando+=("$p")
        fi
    done
    (( ${#faltando[@]} )) && aviso "Não estão nos repositórios (pulados): ${faltando[*]}"
    # --assume-installed dmenu: o clipmenu depende do pacote dmenu, mas o dmenu
    # daqui (com patches, em /usr/local) já cumpre esse papel
    (( ${#ok[@]} )) && sudo pacman -S --needed --noconfirm --assume-installed dmenu "${ok[@]}"
    return 0
}

# ---------------------------------------------------------------- pacotes
if (( pacotes )); then
    if ! command -v pacman >/dev/null; then
        aviso "pacman não encontrado: este script é para Arch. Use --sem-pacotes."
        exit 1
    fi

    listas=("$DOT/packages.txt" "$DOT/packages-$maquina.txt")
    (( apps ))   && listas+=("$DOT/packages-apps.txt")
    (( extras )) && listas+=("$DOT/packages-extras.txt")

    if (( apps )) && ! grep -q '^\[multilib\]' /etc/pacman.conf; then
        aviso "[multilib] desligado em /etc/pacman.conf: steam e lib32-* serão pulados."
        echo "    Descomente as linhas [multilib] e Include, rode sudo pacman -Sy e repita."
    fi

    for l in "${listas[@]}"; do
        passo "Instalando pacotes ($(basename "$l"))"
        instalar_pacman "$l"
    done

    aur_pacotes=()
    for l in "${listas[@]}"; do
        mapfile -t -O "${#aur_pacotes[@]}" aur_pacotes < <(lista_aur "$l")
    done
    if (( ${#aur_pacotes[@]} )); then
        passo "Instalando pacotes do AUR (linhas aur: das listas)"
        aur=$(command -v yay || command -v paru || true)
        if [ -n "$aur" ]; then
            "$aur" -S --needed --noconfirm "${aur_pacotes[@]}" ||
                aviso "Falhou a instalação pelo AUR: ${aur_pacotes[*]}"
        else
            aviso "Sem yay/paru: instale o yay (veja INSTALAR_DESKTOP.md) e rode de novo."
            echo "    Ficaram faltando: ${aur_pacotes[*]}"
        fi
    fi
fi

# ---------------------------------------------------------------- submódulos
passo "Baixando os submódulos (dwm, dmenu, st, slock, dwmblocks, nvim)"
git -C "$DOT" submodule update --init --recursive

# ---------------------------------------------------------------- ~/.source
# O dwmblocks procura os scripts em ~/.source/dwmblocks/scripts
if [ "$DOT" != "$(readlink -f "$HOME/.source" 2>/dev/null || true)" ]; then
    passo "Ligando ~/.source a $DOT"
    link "$DOT" "$HOME/.source"
fi

# ---------------------------------------------------------------- compilar
if (( compilar )); then
    for p in "${PROGRAMAS[@]}"; do
        passo "Compilando e instalando $p"
        (
            cd "$DOT/$p"
            [ -f config.h ] || [ ! -f config.def.h ] || cp config.def.h config.h
            make clean >/dev/null
            make
            sudo make install
        )
    done
fi

# ---------------------------------------------------------------- links
passo "Criando links das configs e scripts"
link "$DOT/scripts"               "$HOME/Scripts"
link "$DOT/config/dunst/dunstrc"  "$HOME/.config/dunst/dunstrc"
link "$DOT/config/Xresources"     "$HOME/.Xresources"
link "$DOT/config/zathura/zathurarc" "$HOME/.config/zathura/zathurarc"
link "$DOT/config/tmux/tmux.conf"  "$HOME/.config/tmux/tmux.conf"
link "$DOT/config/xinitrc"         "$HOME/.xinitrc"
link "$DOT/config/xprofile"        "$HOME/.xprofile"
mkdir -p "$HOME/Pictures/Screenshots"

# shell (bash)
link "$DOT/config/bash/profile"      "$HOME/.profile"
link "$DOT/config/bash/bash_profile" "$HOME/.bash_profile"
link "$DOT/config/bash/bashrc"       "$HOME/.bashrc"

# git: nome, e-mail e o que for sensível ficam em ~/.gitconfig.local (não versionado)
if [ ! -e "$HOME/.gitconfig.local" ]; then
    if [ -f "$HOME/.gitconfig" ] && [ ! -L "$HOME/.gitconfig" ]; then
        cp -p "$HOME/.gitconfig" "$HOME/.gitconfig.local"
        echo "   copia   ~/.gitconfig -> ~/.gitconfig.local (nome e e-mail continuam valendo)"
    else
        cat > "$HOME/.gitconfig.local" <<'MODELO'
# Git só desta máquina (não versionado; incluído pelo ~/.gitconfig). Preencha:
#[user]
#	name = Seu Nome
#	email = voce@exemplo.com
MODELO
        aviso "Preencha nome e e-mail em ~/.gitconfig.local"
    fi
    chmod 600 "$HOME/.gitconfig.local"
fi
link "$DOT/config/git/gitconfig" "$HOME/.gitconfig"

# Neovim (submódulo nvim/)
link "$DOT/nvim" "$HOME/.config/nvim"

# mpv: o que depende da máquina (o fone USB do audio-device) vai para o
# local.conf, que não é versionado
mpvdir="$HOME/.config/mpv"
if [ ! -e "$mpvdir/local.conf" ]; then
    mkdir -p "$mpvdir"
    if [ -f "$mpvdir/mpv.conf" ] && [ ! -L "$mpvdir/mpv.conf" ]; then
        grep '^audio-device=' "$mpvdir/mpv.conf" > "$mpvdir/local.conf" || true
    else
        : > "$mpvdir/local.conf"
    fi
fi
link "$DOT/config/mpv/mpv.conf" "$mpvdir/mpv.conf"

# aparência (GTK), agenda e LaTeX
link "$DOT/config/gtk/gtk3-settings.ini" "$HOME/.config/gtk-3.0/settings.ini"
link "$DOT/config/gtk/gtkrc-2.0"         "$HOME/.gtkrc-2.0"
link "$DOT/config/calcurse/conf"         "$HOME/.config/calcurse/conf"
link "$DOT/config/calcurse/keys"         "$HOME/.config/calcurse/keys"
link "$DOT/config/latexmkrc"             "$HOME/.latexmk"

# programas padrão (xdg-open). O mimeapps.list não é versionado: ele tem
# nomes que só existem numa máquina (os userapp-Thunderbird-*.desktop).
if command -v xdg-mime >/dev/null; then
    passo "Programas padrão (xdg-mime)"
    padrao() {
        local app="$1"; shift
        if [ -f "/usr/share/applications/$app" ] || [ -f "$HOME/.local/share/applications/$app" ]; then
            xdg-mime default "$app" "$@"
            echo "   padrão  $app"
        fi
    }
    padrao librewolf.desktop        x-scheme-handler/http x-scheme-handler/https text/html
    padrao pcmanfm.desktop          inode/directory
    padrao org.pwmt.zathura-pdf-mupdf.desktop application/pdf application/epub+zip
    padrao qimgv.desktop            image/png image/jpeg image/gif image/webp image/bmp image/svg+xml
    padrao mpv.desktop              video/mp4 video/x-matroska video/webm audio/mpeg audio/flac audio/ogg
    padrao org.neovim.nvim.desktop  text/plain
fi

# Syncthing: sincroniza Documents entre as máquinas (veja o README). Os
# repositórios git ficam de fora (push/pull): o syncthing-ignorar gera o
# .stignore de cada pasta.
if command -v syncthing >/dev/null; then
    if ! systemctl --user is-enabled --quiet syncthing.service 2>/dev/null; then
        passo "Ativando o Syncthing (systemctl --user enable --now syncthing)"
        systemctl --user enable --now syncthing.service ||
            aviso "Não deu para ativar agora (sem sessão do usuário?). Rode depois: systemctl --user enable --now syncthing"
    fi
    echo "   Syncthing: http://127.0.0.1:8384  (pastas e pareamento: veja o README)"
else
    aviso "syncthing não instalado (está no packages.txt): rode ./install.sh sem --so-links"
fi

# sem bipe do alto-falante interno (precisa de root; não é link, é cópia)
if (( compilar )) && ! cmp -s "$DOT/config/modprobe/nobeep.conf" /etc/modprobe.d/nobeep.conf; then
    passo "Desligando o bipe do sistema (/etc/modprobe.d/nobeep.conf)"
    sudo install -Dm644 "$DOT/config/modprobe/nobeep.conf" /etc/modprobe.d/nobeep.conf
    sudo rmmod pcspkr snd_pcsp 2>/dev/null || true
fi

# copia_root <origem no repositório> <destino fora da home>
# Arquivos de sistema (precisam de root): cópia, não link. Só copia se mudou;
# o que já existir no destino vira <nome>.bak-<data>.
copia_root() {
    local src="$1" dst="$2"
    cmp -s "$src" "$dst" && return 0
    passo "Instalando $dst"
    [ -e "$dst" ] && sudo cp -p "$dst" "$dst.bak-$STAMP" && echo "   backup  $dst -> $dst.bak-$STAMP"
    sudo install -Dm644 "$src" "$dst"
}

if (( compilar )); then
    # teclado padrão do X: ABNT2, também para teclados conectados depois.
    # Super+Alt+K alterna para US intl.
    copia_root "$DOT/config/xorg/00-keyboard.conf" /etc/X11/xorg.conf.d/00-keyboard.conf
    # vídeo AMD sem "rasgos" na tela (TearFree)
    copia_root "$DOT/config/xorg/20-amdgpu.conf"   /etc/X11/xorg.conf.d/20-amdgpu.conf
fi

# ---------------------------------------------------------------- avisos
case ":$PATH:" in
    *":$HOME/Scripts:"*) ;;
    *) aviso "$HOME/Scripts não está no PATH. O dwm chama controle.sh, dmenu_mount etc. por lá."
       echo "    Ele entra pelo ~/.profile e pelo ~/.xinitrc: saia e entre de novo na sessão." ;;
esac
grep -qi '^pt_BR.utf8$' < <(locale -a 2>/dev/null) ||
    aviso "Locale pt_BR.UTF-8 não gerado: a data na barra e no slock fica em inglês (veja /etc/locale.gen)."

passo "Pronto. Entre no X com startx (ou reinicie o dwm com Super+Ctrl+Shift+Q)."
echo "    Atalhos e mudanças: $DOT/TUTORIAL.html e $DOT/my-dwm/MUDANCAS.html"

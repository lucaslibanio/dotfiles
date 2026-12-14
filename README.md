# dotfiles

Meu ambiente no Arch Linux: **dwm** + **dwmblocks** + **dmenu** + **st** + **slock**,
os scripts do `~/Scripts` e as configs que eles usam.

## Instalar num computador novo

```sh
git clone --recursive https://github.com/lucaslibanio/dotfiles.git ~/.source
cd ~/.source
./install.sh            # pacotes + compilar + links
startx
```

O clone precisa ir para `~/.source`: o dwmblocks procura os scripts dele lá.

No PC de mesa, siga o [INSTALAR_DESKTOP.md](INSTALAR_DESKTOP.md) (BIOS, discos, HD
compartilhado com o Windows, Syncthing e chave SSH).

O mesmo repositório serve às duas máquinas. O `install.sh` descobre qual é pelo
hostname (`ArchLenovo` → notebook, `ArchDeskLucas` → desktop, tabela `MAQUINAS`
no começo do script); `--maquina notebook|desktop` força a escolha.

Opções do `install.sh`:

| opção | o que faz |
|---|---|
| *(nenhuma)* | instala `packages.txt` + a lista da máquina, compila os 5 programas e cria os links |
| `--apps` | também instala `packages-apps.txt` (navegadores, office, LaTeX, docker, steam, áudio…) |
| `--extras` | também instala `packages-extras.txt` (yt-dlp, scrcpy…) |
| `--maquina notebook\|desktop` | ignora o hostname e usa essa máquina |
| `--sem-pacotes` | não usa o pacman |
| `--so-links` | só cria os links (útil no computador atual) |

Nenhum arquivo é apagado: o que já existir no lugar de um link vira `<nome>.bak-<data>`.

### O que fica fora do repositório

O que é só de uma máquina ou é sensível fica em arquivos `*.local` na home, que
o `.gitignore` nunca deixa versionar (assim como chaves, tokens e históricos):

| arquivo | para quê |
|---|---|
| `~/.gitconfig.local` | nome, e-mail, credenciais do git. Na primeira vez o `install.sh` copia o `~/.gitconfig` antigo para cá; sem ele, cria um modelo para preencher |
| `~/.profile.local`, `~/.bashrc.local` | variáveis e aliases só desta máquina, tokens |
| `~/.config/mpv/local.conf` | `audio-device=` (o fone USB do notebook) |

O `install.sh` também define os programas padrão do `xdg-open` (LibreWolf, pcmanfm,
zathura, qimgv, mpv, nvim) com `xdg-mime`, em vez de versionar o `mimeapps.list`,
que tem nomes que só existem numa máquina.

O LXAppearance e o calcurse reescrevem as próprias configs e podem trocar o link
por um arquivo comum. Depois de mudar o tema ou as teclas, copie o arquivo novo
para `config/` e rode `./install.sh --so-links` de novo.

### Listas de pacotes

| arquivo | quando entra |
|---|---|
| `packages.txt` | sempre, nas duas máquinas (inclui `amd-ucode` e o vídeo AMD: as duas são Ryzen + Radeon) |
| `packages-notebook.txt` | só no notebook: bateria (`cbatticon`, `tlp`), brilho, bluetooth |
| `packages-desktop.txt` | só no PC de mesa: `gparted` (para o HD) |
| `packages-apps.txt` | com `--apps` |
| `packages-extras.txt` | com `--extras` |

Vários pacotes por linha; `#` é comentário. Uma linha que começa com `aur:` lista
pacotes do AUR, instalados com `yay` ou `paru` (sem eles, o script só avisa).
`steam` e `lib32-*` precisam do `[multilib]` ligado em `/etc/pacman.conf`.

Para ver o que está instalado e não está em lista nenhuma:

```sh
comm -23 <(pacman -Qqe | sort) <(sed 's/#.*//; s/^\s*aur://' packages*.txt | tr -s ' ' '\n' | sort -u)
```

## O que tem aqui

| caminho | o que é | vira |
|---|---|---|
| `my-dwm/` | dwm *(submódulo)* | `/usr/local/bin/dwm` |
| `dmenu/` | dmenu + `dmenu_power`, `dmenu_emoji` *(submódulo)* | `/usr/local/bin/` |
| `st/` | st + `st-urlhandler` *(submódulo)* | `/usr/local/bin/` |
| `slock/` | slock *(submódulo)* | `/usr/local/bin/slock` |
| `dwmblocks/` | barra de status + scripts dos blocos *(submódulo)* | `/usr/local/bin/dwmblocks` |
| `scripts/` | scripts do dia a dia | link em `~/Scripts` |
| `config/dunst/dunstrc` | notificações | link em `~/.config/dunst/dunstrc` |
| `config/xinitrc` | inicialização do X | link em `~/.xinitrc` |
| `config/Xresources` | tema padrão (sem pywal) | link em `~/.Xresources` |
| `config/tmux/tmux.conf` | tmux (prefixo Ctrl+a, splits \| e -, hjkl, mouse, copiar estilo vim) | link em `~/.config/tmux/tmux.conf` |
| `config/zathura/zathurarc` | leitor de PDF (modo escuro, SyncTeX com o Neovim) | link em `~/.config/zathura/zathurarc` |
| `nvim/` | Neovim *(submódulo, repositório `nvim`)* | link em `~/.config/nvim` |
| `config/xprofile` | dunst e teclado ABNT2 no login | link em `~/.xprofile` |
| `config/bash/` | `profile` (PATH, EDITOR, Quartus se existir), `bash_profile` (startx na TTY1), `bashrc` (aliases) | links em `~/.profile`, `~/.bash_profile`, `~/.bashrc` |
| `config/git/gitconfig` | git comum às duas máquinas; inclui `~/.gitconfig.local` | link em `~/.gitconfig` |
| `config/mpv/mpv.conf` | mpv; inclui `~/.config/mpv/local.conf` | link em `~/.config/mpv/mpv.conf` |
| `config/gtk/` | tema GTK 3 e GTK 2 (do LXAppearance) | links em `~/.config/gtk-3.0/settings.ini`, `~/.gtkrc-2.0` |
| `config/calcurse/` | `conf` e `keys` da agenda (os compromissos não) | links em `~/.config/calcurse/` |
| `config/latexmkrc` | latexmk com xelatex | link em `~/.latexmk` |
| `config/xorg/00-keyboard.conf` | teclado ABNT2 no X, também para teclados ligados depois | cópia em `/etc/X11/xorg.conf.d/` |
| `config/syncthing/stignore` | modelo de `.stignore` (node_modules, target, .venv, .cache, *.tmp, .git…) | lido pelo `syncthing-ignorar` |
| `config/xorg/20-amdgpu.conf` | vídeo AMD com TearFree (sem "rasgos" na imagem) | cópia em `/etc/X11/xorg.conf.d/` |
| `cheats/` | colas de atalhos (uma por programa, em inglês) | lidas pelo `cheats` |
| `INSTALAR_DESKTOP.md` | passo a passo do PC de mesa | |
| `TUTORIAL.html` | atalhos e recursos de dmenu, st e slock | |
| `my-dwm/MUDANCAS.html` | atalhos do dwm | |

## Scripts

| script | atalho no dwm | o que faz |
|---|---|---|
| `controle.sh` | teclas de volume/brilho | volume (máx. 100%) e brilho com notificação |
| `screenshot_satty.sh` | `Super+Shift+A` / `S` | print de uma área; `-e` abre o editor |
| `dmenu_display` | `Super+Shift+D` | estendido, espelhado, só notebook, só externo |
| `dmenu_mount` | `Super+Shift+M` | monta/desmonta pendrives sem sudo |
| `layout_change.sh` | | alterna teclado ABNT2 ↔ US internacional |
| `clipmenu` (pacote) | `Super+V` | histórico do Ctrl+C (200 itens, na RAM); `clipctl disable` pausa |
| `cheats` | `Super+F1` | colas de atalhos: `cheats st` no terminal, `--menu` no dmenu, `--check` confere com os config.h |
| `tema` | `Super+Shift+T` | liga/desliga as cores do pywal; `tema imagem.jpg` gera cores novas |
| `cripto_pendrive.sh` | | abre/fecha pendrive LUKS (`open /dev/sdb1`) |
| `conserv_mode.sh` | | modo de conservação da bateria (IdeaPad) |
| `camera_cell` | | celular como webcam (scrcpy) |
| `download_music.sh` | | baixa álbuns com yt-dlp |
| `mesa_config.sh` | | mapeia a mesa Wacom no monitor externo (ou no único monitor); roda no login |
| `pomodoro` | | timer pomodoro no terminal |
| `syncthing-ignorar` | | gera o `.stignore` das pastas do Syncthing (modelo + repositórios git de dentro) |

## Arquivos pessoais: Syncthing

Os arquivos pessoais vão de uma máquina para a outra pelo **Syncthing**, direto
entre as duas (sem nuvem). O `install.sh` instala e ativa o serviço
(`systemctl --user enable --now syncthing`); a interface fica em
<http://127.0.0.1:8384>. O passo a passo do pareamento está no
[INSTALAR_DESKTOP.md](INSTALAR_DESKTOP.md).

**O que sincronizar:** uma pasta do Syncthing para cada item abaixo, com o mesmo
*Folder ID* nas duas máquinas. Não a home inteira: ela tem caches, configs que
este repositório já cuida, históricos e coisas de uma máquina só.

| pasta | sincroniza? |
|---|---|
| `~/Documents` (faculdade, pesquisa, projetos, livros…) | **sim**, ID `documents` |
| `~/Pictures`, `~/Music` | opcional (são pequenas) |
| `~/Downloads`, `~/Videos` | não (grandes e temporárias) |
| `~/.source`, `~/takeovers` e qualquer repositório git | **não**: vão por `git push` / `git pull` |
| `~/Dropbox` | não: fica como está (o Dropbox está em `packages-extras.txt`, se precisar) |

**Versionamento:** em cada pasta, *Editar → Versionamento de arquivos →*
**Lixeira** (*Trash Can*), limpando depois de **30 dias**. O que for apagado ou
sobrescrito pela outra máquina vai para `.stversions/` dentro da pasta e some
sozinho depois de 30 dias.

**Repositórios git ficam de fora.** Sincronizar um repositório pelo Syncthing
mistura arquivos de dois estados do git e corrompe o `.git`. O
`syncthing-ignorar` grava o `.stignore` de cada pasta com o modelo
`config/syncthing/stignore` e o caminho de cada repositório git que encontrar
dentro dela. O `.stignore` não é sincronizado: rode nas **duas** máquinas, ao
configurar e sempre que clonar ou criar um repositório numa pasta sincronizada:

```sh
syncthing-ignorar              # todas as pastas do Syncthing
syncthing-ignorar ~/Documents  # só essa
```

Se o repositório só existir numa das máquinas, clone na outra com `git clone`.

## Dia a dia

Cada programa é um repositório próprio (submódulo). Para mudar o dwm, por exemplo:

```sh
cd ~/.source/my-dwm
# edita, compila, testa...
git commit -am "..." && git push
cd ~/.source
git commit -am "Atualiza dwm" && git push   # registra a versão nova no dotfiles
```

O `git submodule update` deixa cada submódulo num commit solto (*detached HEAD*).
Antes de commitar num deles (por exemplo no Neovim, depois do `:Lazy update`),
volte para o branch:

```sh
cd ~/.source/nvim && git switch main
```

Para trazer as atualizações em outro computador:

```sh
cd ~/.source && git pull && git submodule update --init --recursive && ./install.sh --sem-pacotes
```

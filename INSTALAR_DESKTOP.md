# Instalar o PC de mesa (ArchDeskLucas)

Passo a passo para montar no PC de mesa o mesmo ambiente do notebook, a partir
deste repositório.

| peça | uso |
|---|---|
| ASUS Prime B450M-Gaming/BR, Ryzen 5 5600, AMD RX 9600 XT | |
| NVMe 500 GB (novo) | Arch Linux |
| SSD SATA 480 GB | Windows (**não mexer**) |
| HD 1 TB | metade NTFS (compartilhada com o Windows), metade ext4 (só Linux) |

Ordem geral: **Windows primeiro** (Inicialização Rápida), depois o Arch no NVMe
com os discos SATA desconectados, depois religar os discos, dividir o HD, montar,
instalar o dotfiles, Syncthing e SSH.

---

## 0. Antes de começar (no notebook)

O PC vai clonar tudo do GitHub. Tudo o que estiver só no notebook precisa ser
enviado antes:

```sh
cd ~/.source
for s in my-dwm dmenu st slock dwmblocks nvim; do git -C "$s" status -sb | head -1; done
```

Nenhum submódulo pode aparecer com `[ahead N]`. Se algum aparecer, faça o push
dele (`git -C ~/.source/<submódulo> push`). Depois envie o dotfiles e junte o
branch de trabalho ao `main`:

```sh
git switch main && git merge duas-maquinas && git push
```

Tenha à mão um pendrive com a ISO **recente** do Arch (a RX 9600 XT é RDNA 4 e
precisa de kernel e Mesa novos; uma ISO de 2025 ou mais nova serve).

## 1. Windows: desligar a Inicialização Rápida

Com a Inicialização Rápida ligada, o Windows não desliga de verdade: ele hiberna
e deixa a partição NTFS do HD "travada". O Linux então só consegue montar como
leitura ou se recusa (o `ntfs3` reclama de *volume is dirty*), e escrever nela
pode corromper os arquivos.

No Windows:

1. **Painel de Controle → Hardware e Sons → Opções de Energia →
   Escolher a função dos botões de energia**.
2. **Alterar configurações não disponíveis no momento**.
3. Desmarque **Ligar inicialização rápida (recomendado)** e salve.
4. Para desligar também a hibernação (recomendado): abra o **Prompt de Comando
   como administrador** e rode `powercfg /h off`.

Aproveite para **diminuir a partição NTFS do HD pela metade** aqui, no
**Gerenciamento de Disco** do Windows (botão direito na partição →
*Diminuir volume*). O Windows faz isso com o NTFS melhor que o GParted. O espaço
livre que sobrar vira a partição ext4 no passo 5. **Faça backup do que importa
no HD antes.**

Desligue o Windows pelo menu Iniciar (não reinicie direto para o Linux).

## 2. BIOS (ASUS Prime B450M-Gaming/BR)

Entre na BIOS com **Del** (o menu de boot é **F8**).

- **Versão da BIOS:** a B450 precisa de uma BIOS com suporte ao Ryzen 5000.
  Confira na página da placa, no site da ASUS (*Suporte → Lista de CPUs*), e
  atualize pelo **EZ Flash** se for preciso. Se o PC não der vídeo com o
  Ryzen 5 5600, a causa mais provável é BIOS antiga.
- **Boot → CSM:** **Desativado** (boot só UEFI).
- **Boot → Fast Boot:** desativado.
- **Secure Boot:** *Other OS* (o Arch não vem assinado).
- **AI Tweaker → D.O.C.P.:** ligado, para a memória rodar na velocidade dela.
- **Advanced → CPU → SVM Mode:** ligado (virtualização: GNOME Boxes, Docker).
- **Re-Size BAR / Above 4G Decoding:** ligado, se a sua versão da BIOS tiver
  (melhora o desempenho da RX 9600 XT; exige CSM desativado).

## 3. Instalar o Arch no NVMe, com os discos SATA desconectados

**Desligue o PC e desconecte os cabos de dados SATA** do SSD do Windows e do HD.
Assim não há como instalar o Arch ou o GRUB no disco errado.

Dê o boot pelo pendrive (F8 → a entrada **UEFI:** do pendrive) e instale como no
notebook (com o `archinstall` ou à mão). O que importa:

| item | valor |
|---|---|
| disco | só o NVMe deve aparecer (`lsblk`) |
| partições | EFI de 1 GiB (FAT32, em `/boot`) + raiz ext4 no resto |
| swap | zram (`zram-generator`), como no notebook |
| hostname | **`ArchDeskLucas`** (é por ele que o `install.sh` escolhe a lista do desktop) |
| usuário | `lucas`, no grupo `wheel` (sudo) |
| idioma | `pt_BR.UTF-8` e `en_US.UTF-8` no `/etc/locale.gen` |
| teclado do console | `br-abnt2` |
| fuso | `America/Sao_Paulo` |
| boot | GRUB (UEFI) |
| rede | NetworkManager |
| microcode | `amd-ucode` (o hook `microcode` do mkinitcpio põe ele no initramfs) |

Antes de reiniciar, ainda dentro do sistema novo (`arch-chroot /mnt`):

```sh
systemctl enable NetworkManager
# [multilib] (steam, lib32-*): descomente as duas linhas em /etc/pacman.conf
sed -i '/^#\[multilib\]/,/^#Include/ s/^#//' /etc/pacman.conf
```

Confira com `grep -A1 '^\[multilib\]' /etc/pacman.conf`.

## 4. Religar os discos SATA

Desligue o PC e ligue o SSD do Windows e o HD nas portas **SATA_1 a SATA_4** da
placa. **Não use SATA_5 e SATA_6**: com o NVMe no slot M.2, essas portas podem
ser desativadas.

Ligue o PC. Na BIOS, em **Boot → Boot Option Priorities**, deixe o
**Arch (GRUB) no NVMe** em primeiro.

### Windows no menu do GRUB (opcional)

O Windows continua bootando pelo **F8**. Para ele aparecer no menu do GRUB:

```sh
sudo pacman -S os-prober
echo 'GRUB_DISABLE_OS_PROBER=false' | sudo tee -a /etc/default/grub
sudo grub-mkconfig -o /boot/grub/grub.cfg
```

### Relógio igual ao do Windows

O Windows guarda a hora no relógio da placa como hora local, e o Linux como UTC.
Sem acertar isso, a hora fica 3 horas errada no Windows toda vez que você usa o
Linux:

```sh
sudo timedatectl set-local-rtc 1
```

Confira com `timedatectl`: deve aparecer `RTC in local TZ: yes`.

## 5. Criar a partição ext4 no HD (GParted)

O `gparted` vem do `packages-desktop.txt`. Se ainda não instalou o dotfiles
(passo 6), instale à mão: `sudo pacman -S gparted`.

```sh
lsblk -o NAME,SIZE,FSTYPE,LABEL,MODEL
```

Ache o HD de 1 TB (algo como `sda` ou `sdb`; o **SSD do Windows tem ~480 GB, não
mexa nele**). Abra o GParted e escolha o HD no canto superior direito:

1. Confira que a partição NTFS já está com metade do tamanho (passo 1) e que há
   ~500 GB de **não alocado** depois dela.
2. Botão direito no espaço não alocado → **Novo**: sistema de arquivos **ext4**,
   rótulo `hd-linux`.
3. **Aplicar** (✓).

## 6. Montar as partições do HD no fstab, pelo UUID

```sh
sudo mkdir -p /mnt/hd-windows /mnt/hd-linux
sudo blkid | grep -Ei 'ntfs|hd-linux'
```

Anote o `UUID="..."` da partição NTFS e da ext4 e acrescente ao `/etc/fstab`
(`sudoedit /etc/fstab`), trocando os UUIDs:

```
# HD 1 TB: metade NTFS (compartilhada com o Windows), metade ext4 (só Linux)
UUID=XXXXXXXXXXXXXXXX                      /mnt/hd-windows  ntfs3  rw,uid=1000,gid=1000,umask=022,windows_names,nofail,x-systemd.device-timeout=10s  0 0
UUID=xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx  /mnt/hd-linux    ext4   defaults,noatime,nofail,x-systemd.device-timeout=10s  0 2
```

- `ntfs3`: o driver NTFS do kernel (mais rápido que o `ntfs-3g`).
- `uid`/`gid`: os arquivos do NTFS ficam no seu usuário. Confira o seu número
  com `id -u`.
- `windows_names`: não deixa o Linux criar nomes que o Windows não aceita
  (`:`, `?`, `*`…).
- `nofail`: se o HD falhar ou for desligado, o boot continua em vez de travar.

Teste sem reiniciar:

```sh
sudo systemctl daemon-reload
sudo mount -a
sudo chown lucas:lucas /mnt/hd-linux   # só na primeira vez: a ext4 nova é do root
findmnt /mnt/hd-windows /mnt/hd-linux
```

Se a NTFS não montar ou montar só como leitura, o Windows ainda está
hibernando: volte ao passo 1.

## 7. Clonar o dotfiles e rodar o install.sh

O `install.sh` usa o `yay` para os pacotes do AUR. Instale o yay primeiro:

```sh
sudo pacman -S --needed git base-devel
git clone https://aur.archlinux.org/yay-bin.git /tmp/yay-bin
cd /tmp/yay-bin && makepkg -si
```

Clone o dotfiles **em `~/.source`** (o dwmblocks procura os scripts lá) e rode o
`install.sh`. Pelo hostname `ArchDeskLucas` ele escolhe o
`packages-desktop.txt` sozinho:

```sh
git clone --recursive https://github.com/lucaslibanio/dotfiles.git ~/.source
cd ~/.source
./install.sh --apps     # pacotes comuns + desktop + aplicativos, compila e cria os links
```

Se o hostname for outro, force: `./install.sh --apps --maquina desktop`.

O `install.sh` cria o `~/.gitconfig.local` como modelo. Preencha nome e e-mail
(`nvim ~/.gitconfig.local`).

Saia e entre de novo na TTY1: o `.bash_profile` roda o `startx`. Confira:

- **barra:** `Kbd | Vol | Mem | data`, **sem `Bat:` nem `Bri:`** (o PC não tem
  bateria nem backlight);
- **vídeo:** `lspci -k | grep -A3 VGA` deve mostrar `Kernel driver in use: amdgpu`;
- **teclado:** ABNT2; `Super+Alt+K` alterna para US internacional;
- **atalhos:** `Super+Shift+Enter` (st), `Super+W` (LibreWolf), `Super+E` (pcmanfm),
  `Super+F1` (colas).

## 8. Syncthing: parear com o notebook

O `install.sh` já instalou e ativou o Syncthing nas duas máquinas
(`systemctl --user enable --now syncthing`). A interface fica em
<http://127.0.0.1:8384>. Veja no README o que sincronizar e por quê.

**No notebook** (primeiro, porque é ele que tem os arquivos):

1. Gere o `.stignore` antes de compartilhar, para os repositórios git ficarem de
   fora: `syncthing-ignorar ~/Documents`.
2. Na interface: **Adicionar pasta** → caminho `~/Documents`, **ID da pasta
   `documents`**.
3. Aba **Versionamento de arquivos** → **Lixeira**, limpar depois de **30** dias.

**No PC:**

1. Na interface: **Ações → Mostrar ID** e copie o ID do PC.
2. **No notebook:** **Adicionar dispositivo remoto** → cole o ID do PC, nome
   `ArchDeskLucas`. Na aba **Compartilhamento**, marque a pasta `documents`.
3. **No PC** vão aparecer dois avisos: aceite o dispositivo (`ArchLenovo`) e
   depois a pasta `documents`, com o caminho **`~/Documents`**. Na aba
   **Versionamento de arquivos**, escolha **Lixeira**, 30 dias.
4. Depois que a pasta aparecer no PC: `syncthing-ignorar ~/Documents`.

A primeira sincronização (~5 GB) leva alguns minutos na rede local. Os
repositórios git que estão em `~/Documents` no notebook **não vêm**: clone cada
um no mesmo caminho com `git clone` (depois do passo 9) e rode
`syncthing-ignorar` de novo nas duas máquinas.

## 9. Chave SSH nova para o GitHub

Cada máquina tem a sua chave. Não copie a do notebook.

```sh
ssh-keygen -t ed25519 -C "ArchDeskLucas"     # Enter para o caminho padrão; crie uma senha
cat ~/.ssh/id_ed25519.pub
```

Copie a linha que aparecer e cole em **GitHub → Settings → SSH and GPG keys →
New SSH key**, com o título `ArchDeskLucas`. Ou, com o `github-cli` (já vem no
`--apps`):

```sh
gh auth login            # escolha SSH e a chave id_ed25519.pub
```

Teste:

```sh
ssh -T git@github.com    # "Hi lucaslibanio! You've successfully authenticated"
```

O dotfiles e os submódulos foram clonados por https. O `~/.gitconfig` do
dotfiles tem `pushInsteadOf`, então o `git push` já vai por SSH sem trocar nada.

## 10. Conferência final

- [ ] O Windows boota (F8 ou pelo GRUB) e a hora dele está certa.
- [ ] `/mnt/hd-windows` e `/mnt/hd-linux` montam no boot (`findmnt`).
- [ ] A barra está sem `Bat:` e `Bri:`.
- [ ] `ssh -T git@github.com` funciona e `git push` no `~/.source` vai.
- [ ] O Syncthing mostra o notebook **Conectado** e a pasta `documents`
      **Atualizada**.
- [ ] `~/Documents/.stignore` lista os repositórios git (`tail ~/Documents/.stignore`).

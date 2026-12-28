#!/usr/bin/env bash

# Instalador do ambiente Linux Mint + i3.
# As configurações existentes são preservadas em backup.

set -Eeuo pipefail

# Validar usuário de execução.
if [[ "$EUID" -eq 0 ]]; then
    printf '[ERRO] Execute este instalador como usuário comum, sem sudo.\n' >&2
    exit 1
fi

# Validar sistema operacional.
if [[ ! -r /etc/os-release ]]; then
    printf '[ERRO] Não foi possível identificar o sistema operacional.\n' >&2
    exit 1
fi

source /etc/os-release

if [[ "${ID:-}" != "linuxmint" ]] &&
   [[ " ${ID_LIKE:-} " != *" ubuntu "* ]] &&
   [[ " ${ID_LIKE:-} " != *" debian "* ]]; then
    printf '[ERRO] Sistema não suportado: %s\n' "${PRETTY_NAME:-desconhecido}" >&2
    printf '[INFO] Este instalador requer Linux Mint ou uma distribuição baseada em Ubuntu/Debian.\n' >&2
    exit 1
fi

PROJECT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"

CONFIG_DIR="$HOME/.config"
BIN_DIR="$HOME/.local/bin"
STATE_DIR="$HOME/.local/state/linux-mint-personalization"

TIMESTAMP="$(date '+%Y%m%d-%H%M%S')"
BACKUP_DIR=""

log() {
    printf '[INFO] %s\n' "$*"
}

warn() {
    printf '[AVISO] %s\n' "$*" >&2
}

error() {
    printf '[ERRO] %s\n' "$*" >&2
    exit 1
}

# Impedir alterações acidentais através de destinos inesperados.
check_destination() {
    local destino="$1"

    if [[ -L "$destino" ]]; then
        error "Destino é um link simbólico. Instalação interrompida: $destino"
    fi

    if [[ -e "$destino" ]]; then
        if [[ -d "$destino" ]]; then
            case "$destino" in
                "$CONFIG_DIR"|"$CONFIG_DIR/i3"|"$CONFIG_DIR/conky"|\
                "$CONFIG_DIR/fastfetch"|"$CONFIG_DIR/nitrogen"|\
                "$HOME/.local"|"$BIN_DIR"|"$HOME/.local/state"|\
                "$STATE_DIR"|"$STATE_DIR/backups")
                    ;;
                *)
                    error "Esperado um arquivo, mas foi encontrado um diretório: $destino"
                    ;;
            esac
        elif [[ ! -f "$destino" ]]; then
            error "Destino não é um arquivo regular: $destino"
        fi
    fi
}

# Verificar estrutura do projeto.
for arquivo in \
    config/i3/config \
    config/conky/conky.conf \
    config/fastfetch/config.jsonc \
    config/nitrogen/nitrogen.cfg \
    scripts/start-desktop.sh \
    scripts/conky-dashboard.sh \
    scripts/power-menu.sh \
    scripts/pokemon \
    scripts/get-network-interface.sh
do
    [[ -f "$PROJECT_DIR/$arquivo" ]] ||
        error "Arquivo necessário não encontrado: $arquivo"
done

# Verificar dependências antes de modificar o sistema.
log "Verificando dependências..."

DEPENDENCIAS_OBRIGATORIAS=(
    bash sed awk mktemp mkdir cp install cmp date basename cat
    dirname rm chmod mv pgrep sleep
    ip i3 i3-msg i3status i3lock xss-lock dex rofi systemctl jq
)

DEPENDENCIAS_OPCIONAIS=(
    conky fastfetch nitrogen volumeicon flameshot
    gnome-terminal pactl nm-applet
)

AUSENTES=()

for comando in "${DEPENDENCIAS_OBRIGATORIAS[@]}"; do
    if command -v "$comando" >/dev/null 2>&1; then
        printf '  [OK] %s\n' "$comando"
    else
        printf '  [AUSENTE - OBRIGATÓRIO] %s\n' "$comando"
        AUSENTES+=("$comando")
    fi
done

for comando in "${DEPENDENCIAS_OPCIONAIS[@]}"; do
    if command -v "$comando" >/dev/null 2>&1; then
        printf '  [OK] %s\n' "$comando"
    else
        printf '  [AVISO - OPCIONAL] %s\n' "$comando"
    fi
done

if (( ${#AUSENTES[@]} > 0 )); then
    error "Instalação cancelada: existem dependências obrigatórias ausentes."
fi

log "Dependências obrigatórias disponíveis."

# Verificar destinos antes de qualquer alteração.
log "Verificando destinos de instalação..."

DESTINOS=(
    "$CONFIG_DIR"
    "$CONFIG_DIR/i3"
    "$CONFIG_DIR/i3/config"
    "$CONFIG_DIR/conky"
    "$CONFIG_DIR/conky/conky.conf"
    "$CONFIG_DIR/fastfetch"
    "$CONFIG_DIR/fastfetch/config.jsonc"
    "$CONFIG_DIR/nitrogen"
    "$CONFIG_DIR/nitrogen/nitrogen.cfg"
    "$HOME/.local"
    "$BIN_DIR"
    "$BIN_DIR/start-desktop.sh"
    "$BIN_DIR/conky-dashboard.sh"
    "$BIN_DIR/power-menu"
    "$BIN_DIR/pokemon"
    "$HOME/.local/state"
    "$STATE_DIR"
    "$STATE_DIR/backups"
)

for destino in "${DESTINOS[@]}"; do
    check_destination "$destino"
done

log "Destinos verificados."

# Apresentar resumo da instalação.
mostrar_cabecalho() {
    local sistema="${PRETTY_NAME:-Sistema desconhecido}"
    local usuario
    local diretorio

    usuario="$(id -un)"
    diretorio="$PROJECT_DIR"

    printf '\n'
    printf '%s\n' '=================================================='
    printf '%s\n' '             LINUX MINT PERSONALIZATION'
    printf '%s\n' '          Ambiente desktop personalizado com i3wm'
    printf '%s\n' '=================================================='
    printf '\n'

    printf '  SISTEMA:     %s\n' "$sistema"
    printf '  USUÁRIO:     %s\n' "$usuario"
    printf '  DIRETÓRIO:   %s\n' "$diretorio"

    printf '\n'
    printf '%s\n' '--------------------------------------------------'
    printf '%s\n' '  [OK] Sistema operacional compatível'
    printf '%s\n' '  [OK] Usuário autorizado'
    printf '%s\n' '  [OK] Estrutura do projeto'
    printf '%s\n' '  [OK] Dependências obrigatórias'
    printf '%s\n' '  [OK] Destinos de instalação'
    printf '%s\n' '--------------------------------------------------'
    printf '\n'
    printf '%s\n' '  Iniciando instalação do ambiente...'
    printf '%s\n' '=================================================='
    printf '\n'
}

mostrar_cabecalho

# Criar diretórios de destino.
mkdir -p \
    "$CONFIG_DIR/i3" \
    "$CONFIG_DIR/conky" \
    "$CONFIG_DIR/fastfetch" \
    "$CONFIG_DIR/nitrogen" \
    "$BIN_DIR" \
    "$STATE_DIR"

# Fazer backup antes de substituir arquivos.
backup_file() {
    local destino="$1"

    if [[ -e "$destino" || -L "$destino" ]]; then

        if [[ -z "$BACKUP_DIR" ]]; then
            mkdir -p "$STATE_DIR/backups"

            BACKUP_DIR="$(mktemp -d \
                "$STATE_DIR/backups/$TIMESTAMP-XXXXXX")"
        fi

        local relativo="${destino#"$HOME"/}"
        local backup="$BACKUP_DIR/$relativo"

        mkdir -p "$(dirname "$backup")"
        cp -a -- "$destino" "$backup"

        log "Backup criado: $backup"
    fi
}

# Instalar arquivo com substituição atômica.
install_file_atomic() {
    local origem="$1"
    local destino="$2"
    local modo="${3:-}"
    local diretorio

    diretorio="$(dirname -- "$destino")"

    TEMP_INSTALL="$(mktemp "$diretorio/.${destino##*/}.tmp.XXXXXX")"

    if [[ -n "$modo" ]]; then
        install -m "$modo" -- "$origem" "$TEMP_INSTALL"
    else
        cp -p -- "$origem" "$TEMP_INSTALL"
    fi

    if ! cmp -s "$origem" "$TEMP_INSTALL"; then
        error "Falha ao preparar o arquivo temporário: $destino"
    fi

    backup_file "$destino"

    mv -f -- "$TEMP_INSTALL" "$destino"
    TEMP_INSTALL=""

    log "Arquivo instalado atomicamente: $destino"
}

# Detectar interface de rede.
INTERFACE="$(bash "$PROJECT_DIR/scripts/get-network-interface.sh")"

if [[ -n "$INTERFACE" ]]; then
    log "Interface detectada: $INTERFACE"
else
    warn "Nenhuma interface de rede padrão foi detectada."
    warn "A seção de rede será removida do Conky."
fi

# Detectar bateria.
BATERIA=""

for item in /sys/class/power_supply/*; do
    if [[ -f "$item/type" ]] &&
       [[ "$(cat "$item/type")" == "Battery" ]]; then
        BATERIA="$(basename "$item")"
        break
    fi
done

if [[ -n "$BATERIA" ]]; then
    log "Bateria detectada: $BATERIA"
else
    warn "Nenhuma bateria detectada."
fi

# Preparar configuração do Conky.
TEMP_CONKY="$(mktemp)"
TEMP_INSTALL=""
TEMP_SECTION=""

cleanup() {
    if [[ -n "$TEMP_CONKY" ]]; then
        rm -f -- "$TEMP_CONKY" || true
    fi

    if [[ -n "$TEMP_INSTALL" ]]; then
        rm -f -- "$TEMP_INSTALL" || true
    fi

    if [[ -n "$TEMP_SECTION" ]]; then
        rm -f -- "$TEMP_SECTION" || true
    fi
}

trap cleanup EXIT

sed \
    -e "s/@NETWORK_INTERFACE@/$INTERFACE/g" \
    -e "s/@BATTERY_DEVICE@/$BATERIA/g" \
    "$PROJECT_DIR/config/conky/conky.conf" > "$TEMP_CONKY"
chmod --reference="$PROJECT_DIR/config/conky/conky.conf" "$TEMP_CONKY"

# Remover uma seção do Conky pelo título.
remover_secao_conky() {
    local titulo="$1"

    TEMP_SECTION="$(mktemp)"

    if ! awk -v titulo="$titulo" '
        index($0, titulo) > 0 {
            ocultar = 1
            next
        }

        ocultar && /\$\{hr\}/ {
            ocultar = 0
            next
        }

        !ocultar {
            print
        }
    ' "$TEMP_CONKY" > "$TEMP_SECTION"; then
        error "Falha ao remover a seção $titulo do Conky."
    fi

    chmod --reference="$TEMP_CONKY" "$TEMP_SECTION"
    mv -- "$TEMP_SECTION" "$TEMP_CONKY"
    TEMP_SECTION=""
}


# Remover rede quando não houver interface disponível.
if [[ -z "$INTERFACE" ]]; then
    remover_secao_conky "REDE"
    log "Seção de rede removida da configuração do Conky."
fi

# Remover bateria quando o equipamento não possuir bateria.
if [[ -z "$BATERIA" ]]; then
    remover_secao_conky "BATERIA"
    log "Seção de bateria removida da configuração do Conky."
fi


# Instalar configurações.
install_config() {
    local origem="$1"
    local destino="$2"

    check_destination "$destino"

    if [[ -f "$destino" ]] && cmp -s "$origem" "$destino"; then
        log "Sem alterações: $destino"
        return
    fi

    install_file_atomic "$origem" "$destino"
}

install_config \
    "$PROJECT_DIR/config/i3/config" \
    "$CONFIG_DIR/i3/config"

check_destination "$CONFIG_DIR/conky/conky.conf"

if [[ -f "$CONFIG_DIR/conky/conky.conf" ]] &&
   cmp -s "$TEMP_CONKY" "$CONFIG_DIR/conky/conky.conf"; then
    log "Sem alterações: $CONFIG_DIR/conky/conky.conf"
else
    install_file_atomic \
        "$TEMP_CONKY" \
        "$CONFIG_DIR/conky/conky.conf"
fi

install_config \
    "$PROJECT_DIR/config/fastfetch/config.jsonc" \
    "$CONFIG_DIR/fastfetch/config.jsonc"

install_config \
    "$PROJECT_DIR/config/nitrogen/nitrogen.cfg" \
    "$CONFIG_DIR/nitrogen/nitrogen.cfg"

# Instalar scripts no diretório pessoal de executáveis.
install_script() {
    local origem="$1"
    local nome="$2"
    local destino="$BIN_DIR/$nome"

    check_destination "$destino"

    if [[ -f "$destino" ]] &&
       cmp -s "$origem" "$destino" &&
       [[ -x "$destino" ]]; then
        log "Sem alterações: $destino"
        return
    fi

    install_file_atomic "$origem" "$destino" "755"

    log "Script instalado: $destino"
}

install_script "$PROJECT_DIR/scripts/start-desktop.sh" "start-desktop.sh"
install_script "$PROJECT_DIR/scripts/conky-dashboard.sh" "conky-dashboard.sh"
install_script "$PROJECT_DIR/scripts/power-menu.sh" "power-menu"
install_script "$PROJECT_DIR/scripts/pokemon" "pokemon"
log "Instalação concluída."

if [[ -n "$BACKUP_DIR" ]]; then
    log "Backups criados em: $BACKUP_DIR"
else
    log "Nenhum backup foi necessário."
fi

log "Reinicie ou recarregue o i3 para aplicar as configurações."

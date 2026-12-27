#!/usr/bin/env bash

# Inicialização dos componentes do ambiente Linux Mint + i3.

set -u

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
CONFIG_DIR="$HOME/.config"
LOG_DIR="$HOME/.local/state/linux-mint-personalization"

mkdir -p "$LOG_DIR"
exec >> "$LOG_DIR/startup.log" 2>&1

log() {
    echo "[$(date '+%F %T')] $*"
}

log "Iniciando ambiente personalizado."

# Restaurar papel de parede.
if command -v nitrogen >/dev/null 2>&1; then
    nitrogen --restore
else
    log "AVISO: Nitrogen não encontrado."
fi

# Iniciar ícone de áudio.
if command -v volumeicon >/dev/null 2>&1; then
    if ! pgrep -u "$UID" -x volumeicon >/dev/null 2>&1; then
        volumeicon &
    fi
else
    log "AVISO: Volumeicon não encontrado."
fi

# Iniciar Conky.
if command -v conky >/dev/null 2>&1; then
    if [[ -f "$CONFIG_DIR/conky/conky.conf" ]]; then
        if ! pgrep -u "$UID" -x conky >/dev/null 2>&1; then
            conky -c "$CONFIG_DIR/conky/conky.conf" &
        fi
    else
        log "AVISO: Configuração do Conky não encontrada."
    fi
else
    log "AVISO: Conky não encontrado."
fi

# Iniciar Fastfetch em uma janela própria.
if command -v fastfetch >/dev/null 2>&1 &&
   command -v gnome-terminal >/dev/null 2>&1 &&
   command -v i3-msg >/dev/null 2>&1 &&
   command -v jq >/dev/null 2>&1; then

    if ! i3-msg -t get_tree 2>/dev/null |
         jq -e '.. | objects | select(.window_properties.class? == "Fastfetch")' \
         >/dev/null 2>&1; then

        gnome-terminal --window \
            --class=Fastfetch \
            --name=Fastfetch \
            --title=Fastfetch \
            -- bash -lc 'fastfetch; exec "${SHELL:-/bin/bash}"' &
    fi
else
    log "AVISO: Fastfetch ou alguma dependência necessária não encontrada."
fi

# Iniciar controlador dos painéis.
if [[ -f "$SCRIPT_DIR/conky-dashboard.sh" ]] &&
   command -v i3-msg >/dev/null 2>&1 &&
   command -v jq >/dev/null 2>&1; then

    if ! pgrep -u "$UID" -f "bash $SCRIPT_DIR/conky-dashboard.sh" >/dev/null 2>&1; then
        bash "$SCRIPT_DIR/conky-dashboard.sh" &
    fi
else
    log "AVISO: Controlador dos painéis ou dependências não encontrados."
fi

log "Inicialização concluída."

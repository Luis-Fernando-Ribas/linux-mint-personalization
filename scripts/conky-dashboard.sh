#!/bin/bash

# Controlador dos painéis Conky e Fastfetch para i3wm.

set -u

# Verificar dependências.
for comando in i3-msg jq; do
    if ! command -v "$comando" >/dev/null 2>&1; then
        echo "Erro: dependência '$comando' não encontrada." >&2
        exit 1
    fi
done

# Encerrar corretamente.
trap 'exit 0' INT TERM

while true; do
    # Identificar workspace atual.
    ws=$(i3-msg -t get_workspaces 2>/dev/null |
        jq -er '.[] | select(.focused == true).name' 2>/dev/null) || {
            sleep 2
            continue
        }

    # Obter árvore de janelas.
    tree=$(i3-msg -t get_tree 2>/dev/null) || {
        sleep 2
        continue
    }

    # Contar janelas de aplicativos.
    windows=$(jq -r --arg ws "$ws" '
        [.. | objects
        | select(.type? == "workspace" and .name == $ws)
        | .. | objects
        | select(
            .window? != null
            and ((.window_properties.class? // "") != "Conky")
            and ((.window_properties.class? // "") != "Fastfetch")
        )]
        | length
    ' <<< "$tree" 2>/dev/null) || {
        sleep 2
        continue
    }

    # Contar painel Conky.
    conky=$(jq -r --arg ws "$ws" '
        [.. | objects
        | select(.type? == "workspace" and .name == $ws)
        | .. | objects
        | select(.window_properties.class? == "Conky")]
        | length
    ' <<< "$tree" 2>/dev/null) || {
        sleep 2
        continue
    }

    # Contar painel Fastfetch.
    fastfetch=$(jq -r --arg ws "$ws" '
        [.. | objects
        | select(.type? == "workspace" and .name == $ws)
        | .. | objects
        | select(.window_properties.class? == "Fastfetch")]
        | length
    ' <<< "$tree" 2>/dev/null) || {
        sleep 2
        continue
    }

    # Validar resultados numéricos.
    if ! [[ "$windows:$conky:$fastfetch" =~ ^[0-9]+:[0-9]+:[0-9]+$ ]]; then
        sleep 2
        continue
    fi

    # Ocultar painéis quando houver aplicativos abertos.
    if (( windows > 0 )); then
        (( conky > 0 )) &&
            i3-msg '[class="Conky"] move scratchpad' >/dev/null 2>&1

        (( fastfetch > 0 )) &&
            i3-msg '[class="Fastfetch"] move scratchpad' >/dev/null 2>&1

    # Restaurar painéis quando a área de trabalho estiver vazia.
    else
        (( conky == 0 )) &&
            i3-msg '[class="Conky"] scratchpad show' >/dev/null 2>&1

        (( fastfetch == 0 )) &&
            i3-msg '[class="Fastfetch"] scratchpad show' >/dev/null 2>&1
    fi

    sleep 1
done

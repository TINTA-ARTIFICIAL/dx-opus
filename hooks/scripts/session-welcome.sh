#!/bin/bash
#
# session-welcome.sh — SessionStart (solo "startup"), D-X-OPUS
#
# Silencioso por defecto. Solo habla cuando la carpeta de trabajo es de
# D-X-OPUS (tiene _editor/ o algún projects/*/config/PROJECT_CONFIG.md) y no
# tiene una configuración de editor rellenada. Nunca busca datos del editor
# dentro del plugin (${CLAUDE_PLUGIN_ROOT}) y nunca hace fallar el arranque.
#
# CHANGELOG:
#   v1.0 - Versión inicial (S8-05)
#   v1.1 - Nota de limitación conocida en cloud (S9-09)
#   v2.0 - Busca en la carpeta de trabajo y calla fuera de D-X-OPUS (S10-01)

export LC_ALL=C

INPUT=""
[ -t 0 ] || INPUT="$(cat)"
CWD="$(printf '%s' "$INPUT" | grep -Eo '"cwd"[[:space:]]*:[[:space:]]*"[^"]*"' | head -n 1 | sed -e 's/^"cwd"[[:space:]]*:[[:space:]]*"//' -e 's/"$//')"

# Devuelve la raíz D-X-OPUS correspondiente a una carpeta, si la hay.
dxopus_root() {
    local d="$1" f
    [ -n "$d" ] && [ -d "$d" ] || return 1
    if [ -f "$d/config/PROJECT_CONFIG.md" ] && [ "$(basename "$(dirname "$d")")" = "projects" ]; then
        d="$(dirname "$(dirname "$d")")"
    fi
    if [ -d "$d/_editor" ]; then
        printf '%s' "$d"
        return 0
    fi
    for f in "$d"/projects/*/config/PROJECT_CONFIG.md; do
        if [ -f "$f" ]; then
            printf '%s' "$d"
            return 0
        fi
    done
    return 1
}

ROOT=""
for candidate in "${CLAUDE_PROJECT_DIR:-}" "$CWD" "$PWD"; do
    ROOT="$(dxopus_root "$candidate")" && break
done
[ -n "$ROOT" ] || exit 0

CONFIG="$ROOT/_editor/config/EDITOR_CONFIG.md"
if [ -f "$CONFIG" ]; then
    NAME="$(grep -m1 '^editor_name:' "$CONFIG" 2>/dev/null | sed -e 's/^editor_name:[[:space:]]*//' -e 's/[[:space:]]*$//')"
    case "$NAME" in
        "" | \[*\]) ;;
        *) exit 0 ;;
    esac
fi

cat <<'EOF'
Contexto de sesión — D-X-OPUS: esta carpeta de trabajo es de D-X-OPUS pero no tiene una configuración de editor completa (_editor/config/EDITOR_CONFIG.md).

Compruébalo en la carpeta de trabajo antes de afirmar nada. Si de verdad falta, ofrece la skill `setup` sin ejecutarla. Si el editor pide otra cosa, atiende eso primero.
EOF
exit 0

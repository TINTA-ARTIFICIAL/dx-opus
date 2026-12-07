#!/bin/bash
#
# guard-artifacts.sh — PreToolUse (Write|Edit), D-X-OPUS (S10-05)
#
# Guardia determinista, sin llamadas a ningún modelo y de solo lectura.
# Calla (exit 0 sin salida) salvo al CREAR, dentro de un proyecto D-X-OPUS:
#   - un informe de investigación nuevo (*_R_REPORT_*): pide confirmar el plan.
#   - un borrador de post nuevo (*_WP_POST_*) sin investigación en disco ni
#     decisión registrada de prescindir de ella (research_skipped: true).
# Patrones de nombre: _system/resources/AUTO_SAVE_CONFIG.yaml.
#
# Ante cualquier duda o error, calla: nunca debe bloquear el trabajo.

export LC_ALL=C

INPUT="$(cat)"

json_string() {
    printf '%s' "$INPUT" \
        | grep -Eo "\"$1\"[[:space:]]*:[[:space:]]*\"([^\"\\\\]|\\\\.)*\"" \
        | head -n 1 \
        | sed -e "s/^\"$1\"[[:space:]]*:[[:space:]]*\"//" -e 's/"$//' -e 's/\\\//\//g' -e 's/\\"/"/g'
}

ask() {
    printf '{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"ask","permissionDecisionReason":"%s"}}\n' "$1"
    exit 0
}

has_match() {
    local f
    for f in "$@"; do
        [ -e "$f" ] && return 0
    done
    return 1
}

FILE_PATH="$(json_string file_path)"
[ -n "$FILE_PATH" ] || exit 0

case "$FILE_PATH" in
    /*) ;;
    *) FILE_PATH="$(json_string cwd)/$FILE_PATH" ;;
esac

case "$FILE_PATH" in
    */projects/*/R_research/*_R_REPORT_*.md | */projects/*/WP_writing_post/*_R_REPORT_*.md) KIND=report ;;
    */projects/*/WP_writing_post/*_WP_POST_*.md) KIND=post ;;
    *) exit 0 ;;
esac

# Editar algo que ya existe no vuelve a preguntar.
[ -e "$FILE_PATH" ] && exit 0

DIR="${FILE_PATH%/*}"
NAME="${FILE_PATH##*/}"

if [ "$KIND" = "report" ]; then
    # Una versión nueva de un informe que ya existe tampoco pregunta.
    has_match "$DIR/${NAME%_v*.md}"_v*.md && exit 0
    ask "Vas a guardar un informe de investigación nuevo. ¿Has revisado y aprobado el plan de investigación y las instrucciones de escritura?"
fi

# KIND=post
has_match "$DIR/${NAME%_v*.md}"_v*.md && exit 0

PROJECT_DIR="${FILE_PATH%/WP_writing_post/*}"
for folder in "$PROJECT_DIR/R_research" "$DIR"; do
    has_match "$folder"/*_R_DEEP_DIVE_* "$folder"/*_R_REPORT_* && exit 0
done

SKIP='research_skipped:[[:space:]]*true'
printf '%s' "$INPUT" | grep -Eq "$SKIP" && exit 0
case "$DIR" in
    */WP_writing_post) ;;  # borrador suelto: no mirar decisiones de otros posts
    *) grep -rEq "$SKIP" "$DIR" 2>/dev/null && exit 0 ;;
esac

ask "Vas a guardar el borrador de un post y no encuentro investigación previa ni constancia de que decidieras prescindir de ella. ¿Lo guardamos igualmente?"

#!/usr/bin/env bash
# Actions partagees, a sourcer depuis les adaptateurs deployes (docs/hooks.md).
# Le chargement definit seulement les fonctions ; l'adaptateur active son mode
# shell strict, valide l'entree, choisit le cwd puis appelle l'action voulue.

# Lit stdin jusqu'a EOF et exige un unique objet JSON, sans valider ses champs.
# Emet cet objet en JSON compact sur stdout pour les fonctions suivantes.
# Retour : 0 si valide ; 2 avec diagnostic stderr si parsing/type/cardinalite
# invalide ou si jq echoue. Aucune lecture ni modification de fichier.
read_hook_input() {
  jq -ces 'select(length == 1) | .[0] | select(type == "object")' || {
    printf '%s\n' 'hook: expected one JSON object on stdin' >&2
    return 2
  }
}

# $1 : objet JSON deja valide par read_hook_input (protocole Claude).
# Emet tool_input.file_path brut sur stdout : chaine non vide, sans caracteres
# de controle. Ne resout pas le chemin et ne verifie pas son existence.
# Retour : 0 si valide ; 2 avec diagnostic stderr sinon.
read_file_path() {
  jq -er '.tool_input.file_path | select(type == "string" and length > 0)
    | select(test("[[:cntrl:]]") | not)' <<<"$1" || {
    printf '%s\n' 'hook: expected a nonempty tool_input.file_path without control characters' >&2
    return 2
  }
}

# $1 : objet JSON deja valide par read_hook_input.
# Change le repertoire du shell appelant vers cwd, ou conserve le repertoire
# courant si ce champ est absent. Un cwd relatif part du repertoire courant.
# A appeler avant les actions de fichiers ; le repertoire n'est pas restaure.
# Retour : 0 apres cd ; 2 avec diagnostic stderr si cwd est invalide/inaccessible.
change_hook_directory() {
  local directory
  directory=$(jq -er '(if has("cwd") then .cwd else "." end)
    | select(type == "string" and length > 0)
    | select(test("[[:cntrl:]]") | not)' <<<"$1") || {
    printf '%s\n' 'hook: invalid cwd' >&2
    return 2
  }
  cd -- "$directory" || return 2
}

# $@ : chemins deja valides par l'adaptateur, un argument par fichier.
# Refuse le premier basename .env ou .env.* (dont .env.example), sans toucher
# au disque. Ce controle lexical ne suit pas les symlinks et n'est pas une sandbox.
# Retour : 0 si aucun nom protege ; 2 avec diagnostic stderr au premier refus.
# Stdout reste vide ; une liste vide est acceptee.
protect_files() {
  local file
  for file in "$@"; do
    case "${file##*/}" in
      .env|.env.*)
        printf 'Fichier protege : %s\nModifie-le manuellement si necessaire.\n' "$file" >&2
        return 2
        ;;
    esac
  done
}

# $1 : chemin absolu d'un fichier Rust existant.
# Emet l'edition que cargo fmt passerait a rustfmt : celle du [package] du
# Cargo.toml le plus proche, heritee de [workspace.package] si
# `edition.workspace = true`, 2015 si la cle manque (defaut de Cargo), 2021 hors
# de tout crate. Lecture ligne a ligne, sans parseur TOML : une edition ecrite
# sur plusieurs lignes ou par une table en ligne [package] n'est pas reconnue.
rust_edition() {
  local dir="${1%/*}" section=package value
  while :; do
    if [ -f "$dir/Cargo.toml" ]; then
      value=$(awk -v want="$section" '
        /^[[:space:]]*\[/ {
          current = $0
          sub(/^[[:space:]]*\[/, "", current)
          sub(/\][[:space:]]*(#.*)?$/, "", current)
          gsub(/[[:space:]]/, "", current)
          if (current == want) seen = 1
          next
        }
        current == want && /^[[:space:]]*edition[[:space:]]*[.=]/ {
          if ($0 ~ /workspace/) { print "workspace"; done = 1; exit }
          if (match($0, /"20[0-9][0-9]"/)) {
            print substr($0, RSTART + 1, 4); done = 1; exit
          }
        }
        END { if (!done && seen) print "absent" }
      ' "$dir/Cargo.toml")
      case "$section:$value" in
        *:20[0-9][0-9])
          printf '%s\n' "$value"
          return 0
          ;;
        package:workspace)
          # La racine du workspace peut etre ce meme manifeste.
          section=workspace.package
          continue
          ;;
        package:absent)
          printf '2015\n'
          return 0
          ;;
      esac
    fi
    [ -n "$dir" ] || break
    dir="${dir%/*}"
  done
  printf '2021\n'
}

# $@ : chemins deja valides, relatifs au cwd choisi ou absolus.
# Modifie les fichiers existants en place selon leur extension ; pour Python,
# ruff check --fix-only peut aussi corriger du code apres ruff format, sauf les
# imports inutilises (F401) : un import ecrit avant son usage serait supprime.
# Fichier absent/extension inconnue : ignore. Outil absent : diagnostic stderr,
# puis poursuite. Les outils sont cherches sur PATH, sans installation implicite.
# Retour : 0 si traite/ignore ; premier code d'echec d'un outil sinon. Ses sorties
# vont sur stderr et les modifications deja faites ne sont pas annulees.
# Un retour 0 ne certifie donc ni le formatage de tous les fichiers ni le lint.
format_files() {
  local file extension
  local -a formatter
  for file in "$@"; do
    [ -f "$file" ] || continue
    # Absolute paths also keep leading '-' filenames out of CLI option parsing.
    case "$file" in /*) ;; *) file="$PWD/$file" ;; esac
    extension="${file##*.}"
    case "$extension" in
      py) formatter=(ruff format --quiet) ;;
      rs) formatter=(rustfmt --edition "$(rust_edition "$file")") ;;
      ts|tsx|js|jsx|json|jsonc|css) formatter=(biome format --write) ;;
      html|md|yaml|yml) formatter=(prettier --write --log-level silent) ;;
      *) continue ;;
    esac
    if ! command -v "${formatter[0]}" >/dev/null 2>&1; then
      printf 'hook: %s unavailable; skipped %s\n' "${formatter[0]}" "$file" >&2
      continue
    fi
    "${formatter[@]}" "$file" >&2 || return $?
    if [ "$extension" = py ]; then
      ruff check --fix-only --unfixable F401 --quiet "$file" >&2 || return $?
    fi
  done
}

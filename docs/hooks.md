# Hooks shell

Les hooks s'executent depuis le dossier `scripts` deploye du harness. Ils
necessitent Bash et, pour les hooks de fichiers, `jq`. Les tests utilisent
des homes temporaires et des outils factices, sans son ni appel de modele.

## Sources et deploiement

`shared/scripts` contient les actions communes et les entrees Claude.
`harnesses/codex/scripts` adapte les patches `apply_patch` au meme traitement
de fichiers. Une entree native remplace l'entree commune du meme nom.
Les chemins des commandes dans les configurations ne changent pas.

Sur macOS/WSL, `scripts` est un dossier reel avec des liens par fichier vers
ces sources. L'installateur remplace l'ancien lien de dossier gere, sauvegarde
les fichiers tiers en collision et preserve les fichiers tiers d'autres noms.
Windows recoit des fichiers reels combines dans son dossier `scripts` gere
par le manifeste ; aucune dependance a un lien vers le depot.

OpenCode conserve ses formateurs natifs et ne recoit pas ces hooks shell.

## Formatage et protection

Les entrees lisent un objet JSON sur stdin. Claude fournit
`tool_input.file_path`, chaine non vide. Codex fournit `tool_input.command`,
un patch encadre par `*** Begin Patch` et `*** End Patch`. L'adaptateur extrait
les chemins Add/Update/Delete et les destinations `*** Move to:`. Il ne valide
pas toute la grammaire des hunks ; le moteur `apply_patch` reste responsable
de leur interpretation.

Les chemins relatifs sont resolus depuis `cwd` si fourni, sinon depuis le
repertoire courant. Les espaces sont acceptes ; les caracteres de controle
dans les chemins sont refuses. Une entree invalide ou sans chemin exploitable
produit un diagnostic sur stderr et le code 2. Codex renvoie `{}` sur stdout
apres succes ; les entrees Claude restent muettes sur stdout.

| Entree                            | Action                                                            | Resultat                                                                      |
| --------------------------------- | ----------------------------------------------------------------- | ----------------------------------------------------------------------------- |
| `protect-env.sh` (PreToolUse)     | Refuse tout basename `.env` ou `.env.*`, y compris `.env.example` | 2 avec diagnostic si protege, 0 sinon                                         |
| `format-on-save.sh` (PostToolUse) | Traite les fichiers existants selon leur extension                | 0 si traite ou ignore ; erreur du formateur propagee sur stderr avec son code |

La protection porte sur les noms fournis par ces outils. Elle ne couvre pas
les ecritures par shell, les autres outils ni la resolution des liens symboliques.
Elle ne constitue pas une sandbox.

Pour Python, le hook lance `ruff format` puis `ruff check --fix-only --unfixable F401`.
Ruff garde les imports encore inutilises entre deux editions. Les violations
restantes relevent du lint du projet. Une erreur d'execution reste un echec.

Pour Rust, `rustfmt` recoit l'edition que `cargo fmt` passerait : celle du
`Cargo.toml` le plus proche, heritee du workspace si besoin, 2015 sans cle et
2021 hors de tout crate. Avec une edition fixe, une crate 2024 etait reformatee
en style 2021 (ordre des imports) et `cargo fmt --check` echouait en CI.

Les autres formateurs sont `biome format --write` pour TS/JS/JSON/JSONC/CSS,
et `prettier --write` pour HTML/Markdown/YAML. Ruff peut donc corriger du code,
au-dela de sa mise en forme. Un outil absent est ignore avec un diagnostic ;
un outil present qui echoue ne produit pas un faux succes. Aucun outil n'est
installe par le hook. Ces actions ne remplacent ni lint, ni typage, ni tests
du projet et ne garantissent pas le respect de versions epinglees au projet.

## Notification sonore

`notify-sound.sh` cherche l'asset dans `../assets` par rapport a son chemin
deployee. Il utilise, dans l'ordre, `afplay`, PowerShell via WSL, `paplay`,
`ffplay`, puis la cloche du terminal. La lecture est lancee en arriere-plan ;
son lancement ne prouve pas qu'un son a effectivement ete entendu. Un asset
absent est signale sans bloquer la session. Aucun contenu du tour n'est traite.
Les diagnostics du lecteur vont dans `notify-sound.log` a la racine du home
du harness, hors des arbres geres par l'installateur. Le fichier est tronque
a chaque lancement : c'est une aide au diagnostic du dernier son, pas un
historique. Les lecteurs detaches ne gardent pas les pipes du hook ouverts.

## Verification

`bash tests/test-hooks.sh` teste les entrees deployees avec des fichiers et
executables factices. `bash tests/run-all.sh` ajoute les controles de migration,
de preservation, d'idempotence et des copies Windows. Une execution sous WSL
ne remplace pas une verification native macOS/Windows ou une session reelle
dans chaque harness.

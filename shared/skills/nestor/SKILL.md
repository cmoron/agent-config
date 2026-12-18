---
name: nestor
description: Maintenir Nestor sur la VM OpenClaw du NAS, son workspace, sa mémoire, ses automatisations et nestor-config. Distinguer Hermes sur la même VM.
---

# Nestor

Nestor est un assistant IA personnel tournant sur une VM KVM locale (NAS), accessible via Telegram.
Ce skill fournit le contexte nécessaire pour le maintenir et le faire évoluer.

## Accès

- **VM** : `ssh nas ssh cyril@192.168.122.100 '<commande>'` (hors LAN : `home.moron.at`
  à la place de `nas`). La forme `ssh -J nas cyril@192.168.122.100` échoue en
  « Host key verification failed » tant que la clé de la VM n'a pas été acceptée
  une fois en interactif depuis la machine cliente.
  ⚠️ Plusieurs commandes : `ssh nas ssh … 'a; b'` n'exécute que `a` sur la VM, le reste
  part sur le NAS. Passer un script par stdin : `ssh nas ssh cyril@192.168.122.100 bash -s <<'EOF' … EOF`.
- **Config sur VM** : `~/.openclaw/`, qui est le dépôt Git `cmoron/nestor-config`
  (privé). C'est la seule source : il n'y a ni dépôt `~/src/openclaw` ni Ansible.
- **Service** : `systemctl --user status openclaw-gateway`
- **VNC** : `vnc-openclaw.home.moron.at` (pour Chrome manuel si besoin)

## ⚠️ La VM héberge deux agents, pas un

`~/.openclaw` (Nestor) et `~/.hermes` (Hermes) cohabitent sur la même VM et n'ont **rien
en commun**. Tout le reste de ce skill vaut pour Nestor uniquement.

|           | Nestor                                     | Hermes                                                                        |
| --------- | ------------------------------------------ | ----------------------------------------------------------------------------- |
| Conf      | `~/.openclaw/openclaw.json` + `workspace/` | `~/.hermes/config.yaml` + `SOUL.md`, `memories/`, `skills/`, `cron/jobs.json` |
| Runtime   | Node — `openclaw update`, plugins npm      | venv Python — `hermes-agent/venv/bin/python -m hermes_cli.main gateway run`   |
| Services  | `openclaw-gateway`                         | `hermes-gateway`, `hermes-webui`, `hermes-backup.timer`                       |
| Autonomie | heartbeat 30 min + cron                    | cron uniquement (`cron/jobs.json`)                                            |
| Mémoire   | md + index **FTS et vectoriel** par agent  | md bornés + **FTS seul** (standard + trigramme)                               |
| Rôle      | assistant personnel                        | opérateur DecaSaaS / MyPacer                                                  |

**N'applique jamais `openclaw update` / `openclaw plugins` à Hermes** — runtime différent.

⚠️ `hermes-backup.timer` committe et pousse `~/.hermes` chaque nuit à 02:30. Une édition
manuelle de la conf part au prochain tick, y compris une édition ratée.

Autres services sur la VM, hors périmètre de ce skill : `openclaw-studio`,
`openclaw-admin-test`, `paperclip`, `obsidian-sync-cyril`.

## Architecture du service

```
~/.openclaw/
├── openclaw.json          # Config principale (modèles, agents, canaux, heartbeat)
├── .env                   # Clefs API, tokens (ne jamais committer)
├── state/openclaw.sqlite  # État du gateway : cron_jobs, audit, sessions ACP…
├── agents/<id>/           # Un dossier par agent (main, ops, veille, cron, …)
│   ├── agent/openclaw-agent.sqlite   # Index mémoire de CET agent
│   └── sessions/          # Transcripts (11 k+ fichiers pour `main`)
└── workspace/             # Contexte injecté dans l'agent
    ├── SOUL.md            # Personnalité et règles de base
    ├── AGENTS.md          # Instructions de comportement et d'autonomie
    ├── BOOT.md            # Amorçage de session
    ├── IDENTITY.md        # Identité de l'agent
    ├── STYLE.md           # Conventions de rédaction
    ├── TOOLS.md           # Infos setup : comptes, profils, CLIs disponibles
    ├── USER.md            # Profil Cyril + contacts autorisés (Estelle)
    ├── MEMORY.md          # Mémoire persistante de Nestor
    ├── memory/            # Journaux quotidiens + long-term.md
    └── skills/            # Skills maison (cf. § Skills workspace)
```

Les agents `main`, `ops`, `veille`, `cron`, `mypacer-ceo` et `model-lab` partagent le
gateway mais ont chacun leur base mémoire. `agents/claude` et `agents/default` sont des
reliquats sans entrée dans `openclaw.json`.

## Mémoire

Trois couches, à ne pas confondre :

1. **Fichiers markdown** — `MEMORY.md`, `USER.md`, `SOUL.md`, `memory/long-term.md` et
   ~157 journaux `memory/AAAA-MM-JJ.md`. C'est la source de vérité éditable.
2. **Index hybride** (`agents/<id>/agent/openclaw-agent.sqlite`) — les fichiers sont
   découpés en chunks de 400 tokens (overlap 80) puis indexés **deux fois** : FTS5
   `unicode61` (lexical) **et** vectoriel (`text-embedding-3-small`, 1536 dims).
   C'est ce qui donne le rappel sémantique — Hermes, lui, n'a que du lexical.
3. **Transcripts de sessions** — fichiers dans `agents/<id>/sessions/`.

Le cron _Consolidation Mémoire_ (23h) relit les journaux récents et réinjecte les
apprentissages stables dans `USER.md`, `SOUL.md` et `memory/long-term.md`.

## Modèles IA

- **Principal** : `anthropic/claude-opus-5-5`, via le **runtime `claude-cli`** (abonnement Claude)
- **Fallbacks** : `anthropic/claude-sonnet-5-5` (claude-cli), `openai/gpt-6-sol` (runtime `codex`)
- **Utility** : `anthropic/claude-haiku-5-5` ; subagents sur `claude-sonnet-5-5`
- **Heartbeat** : `openai/gpt-6-luna` via codex (OAuth ChatGPT, deux comptes)
- **Providers déclarés** : `ollama-cloud` (renommé depuis `ollama` en 2026.12), `nvidia`,
  `openrouter` (+ OpenAI via codex, Anthropic via claude-cli)

Depuis 2026.10.7, les tours `claude-cli` n'héritent plus de `~/.claude` de la VM
(`CLAUDE.md`, hooks, plugins, MCP) : seuls le workspace et les MCP d'`openclaw.json` comptent.

⚠️ Historique : Nestor a tourné sur Gemini. Si tu y reviens un jour, **ne pas prendre un
modèle « lite » comme principal** — il confond outils natifs et skills.

## Canaux

- **Telegram** — activé, canal réel. Cyril ID `1595199898`, Estelle ID `1344871168`
  (paired, accès limité — pas de tools).
- **WhatsApp** — `enabled: true`, un numéro en `allowFrom`, mais **non lié** (pas de session
  WhatsApp Web) : activé sans être utilisé.
- **Discord** — désactivé.

## Skills workspace

Les skills du registre intégré sont **tous désactivés** : tout passe par les skills
maison de `workspace/skills/`. Le tableau peut dater : `ls workspace/skills/` fait foi.

| Domaine       | Skills                                                              | Notes                                                    |
| ------------- | ------------------------------------------------------------------- | -------------------------------------------------------- |
| Google        | `gog` (gmail, calendar), `gkeep`                                    | `gog` = API, pas de browser ; `gkeep` = browser          |
| Santé & sport | `strava`, `coros`, `withings`, `yazio`, `health-manager`            |                                                          |
| Courses       | `carrefour-shopping`                                                | Browser CDP + Xvfb DISPLAY:1 requis                      |
| Musique       | `tidal-cli`, `kapellmeister-playlist`                               |                                                          |
| Veille        | `tech-veille`, `reddit-veille`, `x-bookmarks-watcher`, `ddg-search` | `tech-veille` **publie dans Docmost**                    |
| Rapports      | `rapport-matinal`                                                   |                                                          |
| Divers        | `brainstorm-team`, `command-center`, `goblin-hood`                  | `goblin-hood` = cycle Robinhood Chain (crons désactivés) |

## Automatismes

- **Heartbeat** : automation `heartbeat-main` (id `69b823b6…`), toutes les **30 min**,
  08:00–22:30 Europe/Paris, session isolée, contexte léger, sans livraison. Plus de bloc
  `agents.defaults.heartbeat` ni de `HEARTBEAT.md` : la checklist vit dans le scratch,
  `openclaw cron scratch <id>`. Silence = `NO_REPLY` seul (`HEARTBEAT_OK` ne fait plus taire).
- **Cron** (stocké dans `state/openclaw.sqlite`, table `cron_jobs`, qui fait foi ;
  le tableau peut dater ; `sqlite3` absent de la VM → lire via `openclaw cron list --all`) :

| Job                        | Quand                | Agent         | Livraison                   |
| -------------------------- | -------------------- | ------------- | --------------------------- |
| Rapport Matinal            | 08:00 tous les jours | `cron`        | Telegram                    |
| Tech Veille                | 21:15 tous les jours | `veille`      | Docmost + Telegram          |
| Consolidation Mémoire      | 23:00 tous les jours | `cron`        | — (silencieux)              |
| Bilan Hebdo Santé          | dimanche 18:00       | `cron`        | Telegram                    |
| Résumé Hebdo Estelle       | lundi 08:00          | `cron`        | Telegram                    |
| Daily Crypto Ecosystem     | 07:30 tous les jours | `finance:*`   | —                           |
| Memory Dreaming            | 03:00 tous les jours | `memory-core` | — (silencieux)              |
| X Bookmarks Watcher        | 21:00                | `veille`      | **désactivé**               |
| Reddit Veille              | 21:30                | `veille`      | **désactivé**               |

## Chrome sur la VM NAS

Chrome tourne en service systemd permanent sur la VM (4 vCPU Ryzen 5 5600GT, 10 GB RAM ; NAS hôte 30 GB) :

- Xvfb + Chrome démarrent au boot, redémarrés automatiquement par systemd si crash
- Sessions Carrefour / Google Keep persistées dans le profil Chrome (`~/.openclaw/browser/chrome-profile`)
- Debug port : `9222` — display : `:1`
- En cas de problème de session : accès VNC via `vnc-openclaw.home.moron.at`

## Mémoire RAM et fuite de la gateway

Ressources VM : **10 GB RAM** et 4 GB de swap. Réduite de 16 le 2026-10-04 sur le NAS, via
`virsh setmem openclaw 10G --live --config` puis `virsh setmaxmem openclaw 10G --config`.
Après restart la gateway tient ~1 GB.

- **Fuite heap connue** : le heap JS principal croît ~150 Mo/jour. Ticket de référence
  openclaw#158417 (plugins re-matérialisés à chaque reload de config), encore ouvert au
  2026-12-18 ; la 2026.12.15 corrige plusieurs causes probables, à mesurer. Contenue par `openclaw-weekly-restart.timer` (user systemd,
  dimanche 04:30 Europe/Paris → `openclaw gateway restart`). Retirer le timer quand le fix est livré.
  Le `.service` hardcode le path Node, comme `openclaw-gateway.service` : bumper les deux ensemble.
- **Suivi** : la gateway logue `[diagnostics/memory]` toutes les 5 min (rss, heap, `workerHeaps`
  par worker) : `journalctl --user -u openclaw-gateway | grep diagnostics/memory`. Historique
  long via atop : `atop -r /var/log/atop/atop_AAAAMMJJ -PPRM` (champ 12 = RSS en KB).
- `diagnostics.heapProfile` est plafonné à 30 s : inutile pour une fuite lente.
- Le cgroup du service compte aussi le page cache (`file` dans `memory.stat`) : regarder `anon`,
  pas `MemoryCurrent`, avant de conclure à une fuite.
- **Orphelins rabbit-agent** : le cron `~/.rabbit-agent/install.sh` lance une nouvelle version sans
  tuer l'ancienne. Vérifier `ps -eo etime,args | grep rabbit-agent/versions` ; une vieille
  version garde `claude -p`, `openclaw-acp`, `hermes acp` vivants (~1 GB vu le 2026-10-04).

## Workflow de modification

La conf vit sur la VM et s'y modifie. Nestor committe et pousse lui-même l'état
courant de `~/.openclaw` vers `cmoron/nestor-config` (`nestor-backup.timer`,
chaque nuit), y compris une édition ratée.

1. Modifier les fichiers dans `~/.openclaw/` sur la VM.
2. Redémarrer si besoin : `ssh nas ssh cyril@192.168.122.100 'systemctl --user restart openclaw-gateway'`
3. Vérifier : status + tester via Telegram.

Un clone local de `nestor-config` sert à lire et à chercher (`git pull` d'abord).
Ne pas pousser depuis ce clone : la VM pousse son propre état et entrerait en
conflit.

Pour les fichiers workspace (SOUL.md, AGENTS.md, etc.), les changements sont lus au prochain message sans redémarrage.

Lire [la procédure de maintenance](references/maintenance.md) avant toute mise à jour OpenClaw ou réauthentification OAuth Codex.

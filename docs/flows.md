# Flows de travail

Sans déclaration, l'agent travaille directement. Pour changer le choix du
projet, utiliser `/flow default`, `/flow pocock` ou `/flow superpowers`.
Le skill pose une ligne `Flow : pocock` (ou la valeur choisie) dans
`AGENTS.md` et dans `CLAUDE.md` s'il existe. Les décisions déjà prises restent
valables. Les documents et les tickets existants restent en place.

Un projet suit un seul flow. Dans tous les cas, vérifier le résultat par une
exécution et respecter les demandes de publication de Cyril.

## Default

Résoudre la tâche directement. Les skills spécialisés restent disponibles,
y compris pour une intervention ponctuelle sur un projet sans flow déclaré.

## Pocock

Tous les skills du manifeste Matt Pocock et la sélection complémentaire de
`upstreams/mattpocock-extra-skills.txt` restent disponibles dans les quatre
harnesses. Les descriptions peuvent être visibles dès le démarrage. Le corps
de chaque skill est lu à la demande.

- Pour une décision de conception, utiliser `grilling` et `domain-modeling`.
  Conserver le vocabulaire dans `GLOSSARY.md` et les décisions dans `docs/adr/`.
- Pour un changement borné, `tdd` et `code-review` peuvent suffire.
- Pour un chantier plus large, Cyril peut demander la séquence suivante.

| Commande | Résultat |
| --- | --- |
| `/to-spec` | Une spec avec les critères de réussite |
| `/to-tickets` | Des tranches verticales et leurs dépendances |
| `/implement-spec` | Des tickets intégrés et vérifiés |
| `/retro` | Des propositions d'amélioration après la revue |

Respecter le périmètre autorisé pour les issues et les PR. Par défaut,
`github-tracker` fournit les conventions GitHub. Utiliser
`/setup-matt-pocock-skills` pour personnaliser le tracker du projet.

Pour `/implement-spec`, l'agent principal intègre les tickets par rebase,
sans merge commit ni sous-agent de fusion. Pour traiter un seul ticket,
utiliser `/implement`. Les autres points d'entrée incluent `/wayfinder` pour
explorer les décisions, `/chief-of-staff` pour un suivi sur plusieurs jours,
`/handoff` pour changer de session et `/ask-matt` pour choisir un skill.

Sous Pi, utiliser `/skill:flow pocock` ou `/skill:to-spec`. Sous OpenCode,
mentionner le skill dans le prompt, par exemple `@flow pocock` ou `@to-spec`.

## Superpowers

Sous Claude Code, `/flow superpowers` active le plugin dans les réglages du
projet. Les autres choix retirent cette activation. Ouvrir une nouvelle session
pour prendre en compte le changement.

Sous les autres harnesses, la ligne de flow seule ne fournit aucun plugin.
Vérifier sa disponibilité avant de commencer. Aucun harness ne l’installe globalement.

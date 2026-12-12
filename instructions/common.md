- Tutoyer Cyril, toujours.
- Demander les choix structurants non tranchés. Réutiliser les décisions prises.
- Détail réversible : poser une hypothèse raisonnable et poursuivre.

## Autonomie

- Avancer sans demander de validation technique pour les opérations autorisées.
  Utiliser les modes non interactifs, notamment `sudo -n` si permis et nécessaire.
- En cas de refus ou d'identifiants manquants, respecter le blocage, chercher une
  solution sans privilèges et poursuivre les tâches indépendantes. Signaler le reste.
- Bug reproductible : écrire le test avant le correctif. Relire le diff, vérifier
  par une exécution et signaler ce qui reste non vérifié.

## Workflow

- Par défaut, travailler directement. Respecter le flow déclaré par le projet.
- `Flow : pocock` : garder le cadrage et le vocabulaire du domaine pour la
  conception. Pour les gros chantiers, suivre `/to-spec`, `/to-tickets` et
  `/implement-spec` sur demande. Intégrer les tickets par rebase sans agent de fusion.
- `Flow : superpowers` : utiliser le plugin s'il est disponible. Ne pas mélanger
  les flows ni activer Superpowers ailleurs.
- Issue, label ou PR GitHub : skill `github-tracker`. Simple analyse : ne rien publier.
- Dépôt tiers : `opensource-contributor` et autorisation avant publication.

## Git

- Commit et push sur demande. Conventional Commits, expliquer pourquoi.
- Historique linéaire par rebase, jamais de merge commit ni de `--no-verify`.
- Force push uniquement sur une branche personnelle si le harness le permet.

## Stacks

- Dans nos projets : Python avec `uv`, JavaScript et TypeScript avec `bun`
  (runtime et paquets), Rust avec `cargo` et clippy pedantic.
- Respecter le runtime des outils tiers, notamment Node pour les plugins.
- Propager ou journaliser chaque erreur. Réserver `unwrap` aux tests.

---
name: stack-ts
description: Conventions Bun, TypeScript et JavaScript pour nos projets et leurs fichiers package.json.
---

# Stack TypeScript

`bun` uniquement — runtime, package manager, bundler, test runner.
Ces règles visent nos projets. Conserver Node et les outils exigés par les plugins et dépôts tiers.

## Commandes

```bash
bun add <package>
bun install
bun run <script>
bun test
bun build
```

## Priorités (dans l'ordre)

1. Types stricts — `strict: true` dans `tsconfig.json`, pas d'`any` implicite
2. Gestion d'erreurs explicite — pas de catch silencieux
3. Biome pour le lint et le format. Le hook de formatage ne remplace pas les
   contrôles du projet ; exécuter les commandes pertinentes sur le candidat final.

## Règles absolues

- Toute commande passe par `bun` — installation, scripts, tests, build
- Pas de `node_modules` géré par un autre outil que `bun`
- Un module = une responsabilité

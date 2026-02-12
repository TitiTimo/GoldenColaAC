# GoldenColaAC

Anti-cheat Roblox en **Luau** (côté serveur), prêt à intégrer.

## Fichiers
- `roblox/ReplicatedStorage/AntiCheatConfig.luau` : configuration des seuils et actions.
- `roblox/ServerScriptService/AntiCheat.server.luau` : détection et sanctions.

## Installation dans Roblox Studio
1. Crée un `ModuleScript` nommé `AntiCheatConfig` dans `ReplicatedStorage`.
2. Copie le contenu de `roblox/ReplicatedStorage/AntiCheatConfig.luau` dedans.
3. Crée un `Script` dans `ServerScriptService`.
4. Copie le contenu de `roblox/ServerScriptService/AntiCheat.server.luau` dedans.

## Ce que ça détecte
- **Speed hack** (vitesse anormale en studs/s)
- **Teleport suspect** (distance instantanée trop grande)
- **Fly hack** (temps en l’air anormal)
- **Tamper stats** (modification `WalkSpeed` / `JumpPower`)

## Conseils
- Commence avec des actions `"log"`, observe, puis passe progressivement en `"kick"`.
- Ajuste les seuils selon ton gameplay (sprint, dash, pads, véhicules, etc.).
- Complète avec une logique **server-authoritative** pour les dégâts, argent et inventaire.

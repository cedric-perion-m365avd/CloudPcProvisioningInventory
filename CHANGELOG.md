# Changelog

Toutes les modifications notables de ce projet sont consignées dans ce fichier.

## [1.0.0] 2026-11-13

### Ajouté

- Script `Get-CloudPcProvisioningInventory.ps1` en lecture seule.
- Inventaire des Cloud PC et des stratégies de provisionnement via `/deviceManagement/virtualEndpoint`.
- Vues `CloudPc`, `Status`, `PolicyUsage` et `Policy`.
- Choix du profil Microsoft Graph beta ou v1.0.
- Export CSV local optionnel compatible avec `-WhatIf` et `-Confirm`.
- Signalement des propriétés attendues absentes de la réponse de l'API.
- Réutilisation possible d'une session Microsoft Graph existante.

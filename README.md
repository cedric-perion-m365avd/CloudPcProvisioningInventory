# CloudPcProvisioningInventory

Outil PowerShell en lecture seule qui dresse l'inventaire des Cloud PC Windows 365 et des stratégies de provisionnement d'un locataire à l'aide de Microsoft Graph.

## À quoi sert l'outil

Le script `Get-CloudPcProvisioningInventory.ps1` constitue une base de référence de l'existant : combien de Cloud PC existent, sous quelles stratégies de provisionnement, avec quels plans de service et dans quels états. Il produit des objets PowerShell que vous pouvez trier, filtrer ou exporter.

Quatre vues sont offertes par le paramètre `-Report` :

- `CloudPc` : une ligne par Cloud PC avec displayName, userPrincipalName, status, provisioningPolicyName, servicePlanName et lastModifiedDateTime (vue par défaut).
- `Status` : nombre de Cloud PC par état, utile pour repérer les postes en échec ou en cours de provisionnement.
- `PolicyUsage` : nombre de Cloud PC par nom de stratégie de provisionnement.
- `Policy` : stratégies de provisionnement telles que renvoyées par l'API.

## Pourquoi maintenant

La newsletter Intune du 25 septembre 2026 relaie l'annonce de disponibilité générale du provisionnement initié par l'utilisateur pour Windows 365. Il ne s'agit donc pas d'une préversion. Dès qu'un utilisateur peut créer son propre poste infonuagique, l'organisation délègue une action qui engage des licences, une stratégie de provisionnement et une image. Une photo de l'existant prise avant l'activation permet ensuite de mesurer l'effet du libre-service plutôt que de le subir.

## Prérequis

- Module PowerShell Microsoft.Graph.Authentication installé et à jour.
- Permission Microsoft Graph CloudPC.Read.All, en délégué ou en application. C'est la seule permission demandée par le script.
- Accès aux points de terminaison documentés sous `/deviceManagement/virtualEndpoint` (`provisioningPolicies` et `cloudPCs`).
- Rôles : les sources ne désignent pas de rôle minimal précis. Elles rappellent en revanche que le rôle Lecteur général ne suffit pas pour toutes les lectures Intune via Graph et peut renvoyer une erreur 401. Le script demande donc explicitement la portée CloudPC.Read.All plutôt que de miser sur un rôle d'annuaire.

L'outil ne contient aucune action qui modifie le locataire. Il n'a donc pas de paramètre `-Apply`. La seule écriture possible est un fichier CSV local optionnel qui respecte `-WhatIf` et `-Confirm`.

## Installation

1. Installez le module Microsoft.Graph.Authentication depuis PowerShell Gallery s'il n'est pas déjà présent.
2. Clonez ce dépôt ou téléchargez le fichier `Get-CloudPcProvisioningInventory.ps1`.
3. Ouvrez une session PowerShell dans le dossier du script.

## Exemples d'utilisation

Inventaire complet avec connexion déléguée :

```powershell
.\Get-CloudPcProvisioningInventory.ps1
```

Répartition par état avec affichage des compteurs :

```powershell
.\Get-CloudPcProvisioningInventory.ps1 -Report Status -InformationAction Continue
```

Nombre de Cloud PC par stratégie sur le profil v1.0 :

```powershell
.\Get-CloudPcProvisioningInventory.ps1 -GraphVersion v1.0 -Report PolicyUsage
```

Export local pour archivage puis simulation de l'export :

```powershell
.\Get-CloudPcProvisioningInventory.ps1 -CsvPath .\cloudpc-baseline.csv
.\Get-CloudPcProvisioningInventory.ps1 -CsvPath .\cloudpc-baseline.csv -WhatIf
```

Réutilisation d'une session Microsoft Graph déjà ouverte avec Connect-MgGraph (par exemple une session d'application) :

```powershell
.\Get-CloudPcProvisioningInventory.ps1 -UseExistingConnection -Report Policy
```

Filtrage des objets en sortie :

```powershell
.\Get-CloudPcProvisioningInventory.ps1 | Where-Object status -ne 'provisioned'
```

## Exemple de sortie

La sortie ci-dessous est entièrement fictive. Elle illustre seulement la forme des objets produits.

```text
PS> .\Get-CloudPcProvisioningInventory.ps1 -Report Status -InformationAction Continue
Provisioning policies: 3
Cloud PCs: 42

Status           Count
provisioned         38
provisioning         3
failed               1

PS> .\Get-CloudPcProvisioningInventory.ps1 | Select-Object -First 1 | Format-List

displayName            : CPC-exemple-01
userPrincipalName      : utilisateur01@exemple.test
status                 : provisioned
provisioningPolicyName : Strategie-Exemple
servicePlanName        : Plan exemple
lastModifiedDateTime   : 2026-10-01T12:00:00Z
```

## Limites connues

- Le profil beta est utilisé par défaut. Vous pouvez passer à v1.0 avec `-GraphVersion` selon votre politique interne.
- Les noms de propriétés comme provisioningPolicyName ou servicePlanName dépendent de ce que renvoie l'API au moment de l'exécution. Le script signale dans le flux d'information toute propriété attendue qui est absente.
- La vue `Policy` renvoie les objets bruts de l'API. Leurs propriétés imbriquées ne se prêtent pas bien à un export CSV.
- L'outil ne distingue pas les Cloud PC créés en libre-service de ceux créés par l'administration. Il fournit la base de comparaison et non cette attribution.
- Un compte administrateur sans licence ou limité au rôle Lecteur général peut recevoir des erreurs 401.
- Validez la version du module et les champs disponibles dans votre environnement avant d'en tirer des conclusions.

## Liens

- Article : [Provisionnement initié par l'utilisateur dans Windows 365 : inventorier vos Cloud PC et stratégies avant d'ouvrir le libre-service](https://trivium365.com/blog/windows-365-provisionnement-initie-par-utilisateur/)
- Microsoft : [General availability: User-initiated provisioning for Windows 365](https://techcommunity.microsoft.com/t5/windows-it-pro-blog/general-availability-user-initiated-provisioning-for-windows-365/ba-p/4557248)
- Source : [Intune Newsletter du 25 septembre 2026](https://andrewstaylor.com/2026/09/25/intune-newsletter-25th-september-2026/)
- Permissions et erreurs 401 : [billet de Roy Klooster](https://rksolutions.nl/posts/thought-global-reader-could-read-everything-intune-says-401/)

## Licence

Distribué sous licence MIT. Voir le fichier `LICENSE`.


## Démonstration en vidéo

https://www.youtube.com/watch?v=hHnIP5i9bHU

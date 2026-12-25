# DevisFlash

DevisFlash est un MVP mobile pour créer et partager des devis avec un lien public de signature.

## Captures d’écran

| Connexion | Tableau de bord |
| --- | --- |
| <img src="docs/images/connexion.png" alt="Écran de connexion DevisFlash" width="220"> | <img src="docs/images/tableau-de-bord.png" alt="Tableau de bord des devis" width="220"> |

| Création d’un devis | Catalogue de prestations |
| --- | --- |
| <img src="docs/images/creation-devis.png" alt="Écran de création d’un devis" width="220"> | <img src="docs/images/catalogue.png" alt="Catalogue des prestations" width="220"> |

| Gestion des clients |
| --- |
| <img src="docs/images/clients.png" alt="Liste et formulaire d’ajout d’un client" width="220"> |

## API .NET

Depuis `DevisFlash.Api` :

```powershell
dotnet restore
dotnet build
dotnet run
```
L'API écoute sur `http://localhost:5000` (et sur l'interface réseau pour l'émulateur Android). SQLite crée `devisflash.db` au premier démarrage et insère des clients et prestations de démonstration.

Routes principales : `/api/clients`, `/api/serviceitems`, `/api/quotes`, `/api/quotes/summary` et `/q/{token}`.

L'API utilise des jetons JWT. Le compte de démonstration local est `demo@devisflash.app` / `Demo1234!`. La clé définie dans `appsettings.json` est réservée au développement local ; remplacez-la avec la variable `Jwt__Key` avant tout déploiement.

## Application Flutter

Depuis `devisflash_app` :

```powershell
flutter pub get
flutter analyze
flutter run
```

L'émulateur Android utilise par défaut `http://10.0.2.2:5000`. Pour cibler l'API depuis un appareil physique ou un autre environnement, configurez l'URL à la compilation :

```powershell
flutter run --dart-define=API_BASE_URL=http://192.168.1.10:5000
```

Le backend et le téléphone doivent être accessibles sur le même réseau. La politique CORS de développement autorise localhost, la boucle locale et l'émulateur Android.

Connectez-vous avec votre compte ou utilisez le compte de démonstration local affiché sur l'écran de connexion. L'inscription crée un espace artisan séparé avec ses propres clients, services et devis.
#

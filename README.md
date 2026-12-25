# DevisFlash

DevisFlash is a mobile MVP for creating and sharing quotes with a public signing link.

## Screenshots

| Sign in | Dashboard |
| --- | --- |
| <img src="docs/images/connexion.png" alt="DevisFlash sign-in screen" width="220"> | <img src="docs/images/tableau-de-bord.png" alt="Quotes dashboard" width="220"> |

| Create a quote | Service catalog |
| --- | --- |
| <img src="docs/images/creation-devis.png" alt="Create a quote screen" width="220"> | <img src="docs/images/catalogue.png" alt="Service catalog" width="220"> |

| Manage clients |
| --- |
| <img src="docs/images/clients.png" alt="Client list and add-client form" width="220"> |

## .NET API

From the `DevisFlash.Api` directory:

```powershell
dotnet restore
dotnet build
dotnet run
```

The API listens on `http://localhost:5000` and on the network interface for Android emulators. On first startup, SQLite creates `devisflash.db` and inserts sample clients and services.

Main routes: `/api/clients`, `/api/serviceitems`, `/api/quotes`, `/api/quotes/summary`, and `/q/{token}`.

The API uses JWTs. The local demo account is `demo@devisflash.app` / `Demo1234!`. The key in `appsettings.json` is for local development only; set the `Jwt__Key` environment variable before deploying.

## Flutter app

From the `devisflash_app` directory:

```powershell
flutter pub get
flutter analyze
flutter run
```

The Android emulator uses `http://10.0.2.2:5000` by default. To connect to the API from a physical device or another environment, set the API URL at build time:

```powershell
flutter run --dart-define=API_BASE_URL=http://192.168.1.10:5000
```

Replace `192.168.1.10` with the IP address of the machine running the API. The backend and device must be reachable on the same network. The development CORS policy allows localhost, loopback addresses, and the Android emulator.

Sign in with your account or use the local demo account shown on the sign-in screen. Registration creates a separate workspace with its own clients, services, and quotes.

# MotoSûr – Application mobile (Flutter)

Application Android de MotoSûr : espace client et espace conducteur.
Elle ne parle qu'à l'API Laravel (dossier `backend/`), jamais à React.

## Prérequis
- Flutter (version stable) et Android SDK installés (`flutter doctor`)
- Un téléphone Android avec le débogage USB, ou un émulateur
- L'API Laravel démarrée (voir le README à la racine du dépôt)

## Installer et lancer

```powershell
cd mobile
flutter pub get
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000
```

Au lancement, l'écran de test doit afficher « API connectée ».

## Adresse de l'API (`API_BASE_URL`)

L'adresse n'est pas écrite en dur : elle se règle à chaque lancement.

| Situation | Valeur |
| --- | --- |
| Émulateur Android (défaut) | `http://10.0.2.2:8000` |
| Téléphone en USB | `http://127.0.0.1:8000` après `adb reverse tcp:8000 tcp:8000` |
| Laravel sur un autre port (ex. 8001) | changer le port aux deux endroits ci-dessus |

Le HTTP non chiffré est autorisé uniquement en mode debug
(`android/app/src/debug/AndroidManifest.xml`).

## Structure

```
lib/
├── main.dart                  assemble le thème, le routeur et les services
├── core/                      infrastructure commune
│   ├── config/app_config.dart       adresse de l'API et délais
│   ├── network/api_client.dart      client HTTP (jeton automatique)
│   ├── network/api_exception.dart   erreurs lisibles pour l'utilisateur
│   ├── storage/token_storage.dart   jeton Sanctum dans le coffre sécurisé
│   ├── router/app_router.dart       navigation (go_router)
│   └── theme/app_theme.dart         couleurs et styles de la charte
├── shared/widgets/            composants réutilisables (bannière hors connexion)
└── features/<module>/         une fonctionnalité par dossier
    ├── data/                  accès à l'API (repository)
    ├── models/                modèles de données
    ├── providers/             état de l'écran (provider)
    └── presentation/          écrans et widgets
```

## Conventions pour les prochains écrans

1. Un dossier par fonctionnalité dans `features/<module>/`.
2. Les appels réseau passent toujours par `ApiClient`, jamais par `Dio` directement :

```dart
final api = context.read<ApiClient>();
final data = await api.get('/health'); // renvoie le contenu de "data"
```

3. Toute erreur arrive sous forme d'`ApiException` : on affiche `e.message`
   et on s'appuie sur `e.type` (non connecté, validation, serveur...).
4. Aucune couleur écrite à la main : utiliser `AppColors` et le thème.
5. Les règles critiques (prix, PIN, permissions) sont décidées par Laravel,
   jamais par l'application.
6. Importer Material avec `package:material_ui/material_ui.dart`.

## Vérifier avant une Pull Request

```powershell
flutter analyze
```
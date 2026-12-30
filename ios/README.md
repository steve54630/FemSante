# FemSanté — application iOS

Application **SwiftUI** (iOS 17+) de FemSanté. Elle reprend le comportement de l'application Android
et partage avec elle la logique du module Kotlin Multiplatform `:shared` (moteur de recommandation).
Les données de santé restent **sur l'appareil**, sans IA ni suivi tiers (voir `CLAUDE.md` et
`docs/passation-ios.md`).

## Ouvrir et compiler

1. Ouvrir `ios/FemSante/FemSante.xcodeproj` dans Xcode.
2. Compiler : une build phase lance Gradle (`:shared:embedAndSignAppleFrameworkForXcode`), il faut
   donc **JDK 21** et `appli/local.properties` (voir `CLAUDE.md`).
3. Les catalogues JSON, les polices, le fond et les photos de recettes sont **copiés depuis les
   ressources Android** par une build phase : aucun doublon dans le dépôt. Les photos sont réduites
   (JPEG, 800 px de large max) pendant la compilation.
4. Tests : **⌘U** dans Xcode (lancés par le développeur).

## Suivre Android

Ce qui suit Android **sans effort**, ce qui demande une action, et le test qui le signale.

| Si tu changes sur Android… | Sur iOS |
|---|---|
| un catalogue JSON (`assets/*.json`) | rien : la build les copie |
| le moteur de recommandation ou le **calcul du cycle** (`:shared`) | rien : iOS appelle le meme code Kotlin |
| le **recap medical** (agregation, libelles, nombres, dates : `appli/shared/.../data/report/`) | rien : iOS appelle le meme code Kotlin (`RecapMedicalKotlin`). Seul le dessin du PDF est a faire des deux cotes (`GenerateurPdfRecap`) |
| la **recette du jour**, les **micronutriments de la phase** ou le filtre « Ma phase » (`appli/shared/.../data/phase/PhaseSelection.kt`) | rien : iOS appelle le meme code Kotlin (`SelectionPhaseKotlin`). Les modeles `Recipe`/`Micronutrient` restent propres a chaque plateforme : la regle ne voit que leurs libelles de phase |
| une **regle du cycle** | mets a jour `appli/shared/testdata/cycle_cases.json` : il est lu par `:shared:jvmTest` (Android) **et** par `CycleTests` (iOS) |
| le **schema Room** (nouvelle version exportee dans `appli/app/schemas/`) | `CycleTests.testLeSchemaIOSCorrespondAuSchemaExporteParAndroid` echoue : ajoute une migration dans `Data/Database/MigrationsBase.swift`, puis mets `versionAndroidSuivie` a jour |
| un ecran | a porter en SwiftUI (non partageable) |

**Base chiffree** : SQLCipher (framework dynamique, telecharge par `ios/scripts/recuperer-sqlcipher.sh`, **pas dans git**,
a lancer une fois sur une machine neuve). Cle de 256 bits aleatoire dans le Trousseau (`ThisDeviceOnly`), fichier
hors sauvegarde iCloud. Si la cle disparait (reinstallation, autre appareil), l'ancienne base est mise de cote
(`femsante.db.illisible-…`), une base neuve la remplace et `ServicesCycle.baseReinitialisee` passe a vrai.

## Arborescence : par couche

```
ios/FemSante/FemSante/
├── App/              point d'entrée : FemSanteApp, ContentView (barre d'onglets), Onglet
├── Domain/           logique pure, sans UI
│   ├── Models/       Recette, PhaseCycle, Recommandation…
│   ├── UseCases/     FiltreRecettes, TagsRecettes
│   └── Sources/      protocoles d'accès aux données (RecettesSource, CatalogueSource…)
├── Data/             d'où viennent les données
│   ├── Repositories/ RecettesRepository, CatalogueTagsRepository (chargent les JSON)
│   ├── Parsers/      RecettesJSON
│   └── Interop/      pont vers Kotlin (import Shared) : MoteurRecommandation, EntreeJournal…
├── Presentation/     tout ce qui s'affiche
│   ├── Screens/      une vue par écran (…View) et leurs assemblages (…Ecran)
│   ├── ViewModels/   état et logique d'un écran (@Observable)
│   └── Components/   morceaux réutilisables : CarteRecette, PuceFiltre, PhotoRecette…
├── DesignSystem/     charte : couleurs, espacements, polices, boutons, fond
├── Demo/             données de démonstration, utilisées en DEBUG seulement
└── Assets.xcassets
ios/FemSante/FemSanteTests/   mêmes dossiers (Domain, Data, Presentation) + fixtures JSON
```

**Sens des dépendances** : `Presentation` → `Domain` ← `Data`. Le `Domain` ne connaît ni SwiftUI ni
Kotlin ; seul `Data/Interop` importe `Shared`. Xcode utilise des groupes synchronisés avec le
disque : un fichier créé dans un dossier est ajouté tout seul à la cible.

## Nomenclature

| Élément | Convention | Exemple |
|---|---|---|
| Types (`struct`, `class`, `enum`, `protocol`) | `UpperCamelCase` | `RecettesViewModel` |
| Fonctions, variables, cas d'`enum` | `lowerCamelCase` | `nombreFiltresActifs`, `.menstruelle` |
| Constantes | `lowerCamelCase` (pas de majuscules) | `phaseRecetteToutes` |
| Booléens | formulés comme une assertion | `estPremium`, `aAcces` |
| Fichiers | **un type par fichier**, nommé comme le type | `PuceFiltre.swift` |
| Extensions | `Type+Fonction.swift` | `Recommandation+Titre.swift` |
| Dossiers | `UpperCamelCase`, pluriel s'il en contient plusieurs | `Components/` |

Suffixes : `…View` (écran), `…ViewModel`, `…Repository`, `…Source` (interface de source de données),
`…JSON` / `…Parser` (lecture d'un format), `…Ecran` (assemblage écran + navigation + démo).

**Langue** : le code est en français (`Recette`, `estPremium`), les mots-clés Swift restent en
anglais ; ne pas mélanger les deux dans un même nom. Les commentaires indiquent l'équivalent
Android (`Recipe.kt`, `RecipeFilter`…). Les identifiants officiels (`Decodable`, `View`, `body`…)
ne se renomment pas.

## Méthode

- On construit **l'apparence des écrans d'abord**, on la compare à Android, puis on les **connecte**
  (navigation, vraies données).
- Les règles du métier viennent du code Android ; une règle discutable est signalée, pas corrigée.
- Commits en français, conventionnels, sans `Co-Authored-By`.

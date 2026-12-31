# Passation : version iOS de FemSanté

État au 29 décembre 2026. À lire au début de la première session sur le Mac, après `CLAUDE.md`.
Ce document ne contient aucun secret. Il vieillit : en cas de doute, le code et `git log` font foi.

## 1. Objectif

Une version iOS de FemSanté, avec :

- une **interface native SwiftUI** ;
- la **logique partagée** avec Android via Kotlin Multiplatform (module `appli/shared`) ;
- l'interface Android (Views + XML) **inchangée**.

Contraintes non négociables : les données de santé restent **sur l'appareil et chiffrées**, pas
d'IA, pas de tracking tiers. Il y a des **délais de production** (date à préciser).

## 2. Méthode de travail voulue par Steve

- Claude **écrit** le code, **explique** ce qu'il fait (avec l'équivalent Android/Kotlin) et fait
  **vérifier** Steve : quoi relire en priorité, quoi tester, quel résultat attendre.
- Steve doit pouvoir maintenir l'appli sans assistant, sans pour autant ralentir le travail.
- Présenter un plan et attendre sa validation avant une fonctionnalité qui touche plusieurs
  fichiers.
- Steve lance lui-même les tests. Demander avant de pousser, fusionner ou supprimer une branche.
- **Branches** : Android sur `feature/android-project` (PC), iOS sur `feature/ios-projet` (Mac). `develop` est la
  référence, ne reçoit que du travail testé, et c'est par elle que chaque poste récupère le travail de l'autre
  (`git pull` sur `develop`, puis fusion dans sa branche). `master` = production. Après une modification de
  `appli/shared`, vérifier aussi la compilation iOS. Détail dans `CLAUDE.md` § « Branches ».
- Commits en français, conventionnels, **sans** ligne `Co-Authored-By`.
- Ne pas « corriger » la casse des identifiants officiels (`com.audreyRetournayDiet.femSante`).

## 3. Décisions déjà prises

| N° | Décision |
|---|---|
| D1 | Le moteur de recommandation reçoit un instantané de la saisie (`JournalSnapshot`), sans Room ; la conversion depuis Room reste côté Android. `isEmotionallyDifficultDay` conservé, `false` par défaut. |
| D2 | Persistance (Room KMP ou SQLDelight) : **à choisir après un essai SQLCipher sur iOS**. Aucun choix avant. |
| D3 | Pas de framework d'injection dans `:shared` (constructeurs) ; Hilt reste côté Android. Réseau : Ktor et kotlinx.serialization pressentis, à confirmer. |
| D4 | Les packages Kotlin sont conservés. |
| D5 | L'instantané comporte 4 sous-structures nullables, avec les noms de champs de Room, limitées à ce que le moteur lit. |
| D6 | Tests de caractérisation avant tout portage, mêmes assertions après. |
| D7 | Gradle en Groovy pour `:shared`. |
| D8 | Cibles `android` et `jvm` pour l'instant ; les cibles iOS s'ajoutent depuis le Mac. |
| D9 | Une branche dédiée par étape ; les essais jetables ne sont pas fusionnés. |
| D10 | Si aucune combinaison de versions ne compile : s'arrêter et rapporter l'erreur exacte et les versions. |

## 4. Où on en est

**Fait**

- Module `:shared` : `RecommendationEngine`, `JournalSnapshot`, `JournalTag`, `ContentRef`, et les
  enums `PainZone`, `DayQuality`, `DifficultyCause`, `PhysicalActivity`.
- Kotlin 2.4.20 (voir les surcharges temporaires dans `CLAUDE.md`).
- Compte développeur Apple en place.
- Suppression de compte (exigée par Apple et Google) : l'API est en production. Il reste l'écran iOS.

**Depuis** : cibles iOS ajoutées à `:shared` et application SwiftUI dans `ios/` (état au §10, échanges entre
postes au §13).

## 5. Machine et matériel

- Mac avec **Xcode 26.7**. Claude Code y sera installé : le travail ne fait pas d'aller-retour
  avec le PC Windows.
- Pas d'iPhone : simulateurs, éventuellement un iPad, puis TestFlight.

## 6. Premier jour

1. Installer Android Studio, le SDK Android 36, un JDK 17 ou 21, et vérifier que Xcode s'ouvre et
   qu'un simulateur démarre.
2. Cloner :
   ```bash
   git clone git@github.com:steve54630/FemSante.git
   cd FemSante && git checkout develop
   ```
3. Créer `appli/local.properties` à partir de `appli/local.properties.example`. Le transférer (ou
   recopier les valeurs) par un moyen sûr, jamais par git. `sdk.dir` vaut en général
   `/Users/<nom>/Library/Android/sdk`.
4. Vérifier que l'existant marche avant de toucher à quoi que ce soit (Steve lance les tests) :
   ```bash
   cd appli
   chmod +x gradlew   # le droit d'exécution n'est pas enregistré dans git
   ./gradlew :app:assembleDebug
   ./gradlew :shared:jvmTest
   ```
5. Le `KeyStore` de signature n'est nécessaire que pour publier Android depuis le Mac.

## 7. Ordre des travaux

1. **Cibles iOS dans `:shared`** (`iosArm64`, `iosSimulatorArm64`) et compilation. Kotlin 2.4.20
   n'est testé officiellement que jusqu'à Xcode 26.4 : en cas d'échec, essayer Kotlin 2.5.0, qui
   demande Gradle 8.14 au minimum. Vérifier le
   [guide de compatibilité](https://kotlinlang.org/docs/multiplatform/multiplatform-compatibility-guide.html)
   avant de changer une version, puis revalider Android avec une **release signée**.
2. **Essai SQLCipher et Keychain** sur simulateur puis iPad. Il décide de D2.
3. **Projet SwiftUI**, avec un premier écran branché sur le moteur.
4. **Socle** : navigation, thème, base chiffrée, API.
5. **Écrans**. Après le socle et trois écrans de difficulté différente, recalculer l'estimation.

Première version réduite possible si les délais l'imposent : journal, cycle, calendrier.

## 8. Points à ne pas oublier côté iOS

- **Sauvegarde iCloud** : exclure la base et les fichiers de santé (Android a `allowBackup=false`).
- **Clé de la base** : dans le Keychain, sans synchronisation iCloud.
- **Contenus** : les catalogues sont des JSON dans `appli/app/src/main/assets`. Décider comment iOS
  les embarque sans les dupliquer.
- **Accès premium** : clé API `acces`. `lifetimeAccess` sert seulement à l'affichage.
- **Suppression de compte** : `POST /user/delete-account` (e-mail et mot de passe). N'effacer les
  données locales qu'après la confirmation du serveur.
- **Essai gratuit** : `POST /user/check-email` renvoie `trialAvailable` ; ne pas proposer l'essai
  quand il vaut `false`.
- **Appels API** : envoyer `Accept: application/json`, et ne pas renvoyer automatiquement une
  requête qui n'est pas rejouable.
- **Paiement** : PayPal ne pourra pas vendre les contenus numériques sur iOS. Les achats intégrés
  Apple sont reportés jusqu'à une appli iOS stable ; **vérifier les règles de l'App Store avant la
  soumission**, car elles conditionnent ce que la première version peut montrer.
- **Publication** : déclarations de confidentialité App Store, TestFlight pour Audrey.
- **Annonce « base réinitialisée » (iOS, faite)** : si la clé du Trousseau disparaît, l'ancienne base est mise de
  côté (`femsante.db.illisible-…`), une base neuve la remplace et `ServicesCycle.baseReinitialisee` passe à vrai.
  L'écran `BaseReinitialiseeView` l'annonce, une seule fois même si l'appli est fermée avant (drapeau `AnnonceBaseReinitialisee`, effacé à la suppression du compte) et avant l'invitation du cycle. Sans lui, la personne voit un calendrier vide sans explication et peut croire
  à un bug. Il dirait simplement ce qui s'est passé (données illisibles sur cet appareil, suivi reparti de zéro,
  pas de sa faute) avec un seul bouton. **Vérifié le 2026-12-30 : Android n'a pas d'équivalent** (voir §11).

## 9. Questions ouvertes

- Date de production, et ce qu'elle vise (Android, iOS, les deux).
- Projet iOS dans ce dépôt, dossier `ios/` (recommandé), ou dépôt séparé.
- Tag émotionnel `isEmotionallyDifficultDay`, à voir avec Audrey avant l'écran de saisie : ajouter
  le champ à la saisie (recommandé), sinon le déduire, ou le retirer.
- Reportés car risqués : déplacer `pain_zone`, changer le type de `user_id`, gérer les fuseaux dans
  les dates. Ne pas fusionner les tables liées à une journée.

## 10. Estimation (recalculée le 2026-12-30)

**Pourquoi la refaire.** La première estimation (8 à 12 semaines à 7 h par jour, 280 à 420 h) datait d'avant tout écran iOS et
demandait elle-même d'être recalculée après le socle et trois écrans de difficultés différentes. C'est fait : le socle,
la base chiffrée, le calcul du cycle partagé, trois écrans difficiles (Calendrier, Saisie, Récap) et Pour toi sont terminés.

**Ce qui est mesuré.** Les 29 et 30 décembre 2026 : 72 commits, de zéro écran à une appli de 4 onglets avec base chiffrée,
journal, calendrier, évolution, récap PDF, Pour toi et les modules Alimentation / Corps / Tête / Boîte à outils.
Les écrans Android sont ~36 classes ; ~30 ont leur équivalent iOS (non branchés pour certains, voir plus bas).
Je ne dispose pas d'un nombre d'heures : le rythme est compté en commits et en écrans, pas en heures.

**Reste à faire côté code** (taille : S = une demi-journée, M = une journée) :

| Lot | Taille | Remarque |
|---|---|---|
| Suppression de compte | S | `ServicesCycle.toutEffacer()` et l'API existent ; exigé par Apple |
| Inscription gratuite, mot de passe oublié | M | à copier d'Android (`CreateFragment`, `ForgottenActivity`), appels API déjà documentés |
| Écrans légaux et documents (`DocFragment`) | S | textes, aucune logique |
| Onboarding | S | |
| Préférences (`PreferencesActivity`) | S | réglages déjà en partie dans `ReglagesCycleView` |
| Brancher les écrans encore en démo (Découvrir, Compte, médias en streaming réel) | M à 2 j | dépend de l'API ; à vérifier un par un |
| Tests restants, indépendance au bundle, relecture d'accessibilité | M | |
| Finitions visuelles demandées par Audrey | variable | aucune estimation sérieuse possible |

Total code estimé : **environ 5 à 8 jours de travail**, contre 8 à 12 semaines au départ. C'est un jugement fondé sur le rythme
des deux derniers jours, qui avait un socle à construire et des décisions déjà prises ; il peut ralentir sur les écrans
reliés à l'API, que l'on n'a pas encore tous touchés.

**Ce qui n'est pas du code et peut décider de la date (non estimé en jours de dev) :**
- **Achats intégrés Apple** : décision produit (Apple impose son système pour un contenu numérique), puis intégration
  (StoreKit) et validation côté serveur. Aucune estimation tant que la décision n'est pas prise (§9).
- **Publication App Store** : fiche (captures, description, confidentialité), revue Apple (délai et rejets possibles,
  surtout pour une appli de santé et un abonnement), TestFlight.
- **SQLCipher** : choix RC ou stable et mentions de licence avant la publication.
- **Test sur un vrai iPhone** : non fait (pas d'appareil). Touchers réels, partage, performance, lecture audio et vidéo en
  conditions réelles : le simulateur ne couvre pas tout.
- **Android** : les étapes de la section 12 sont indépendantes de la sortie iOS.

**Première version réduite** (journal, cycle, calendrier, Pour toi, récap) : **déjà utilisable pour un TestFlight interne**
une fois la suppression de compte faite (exigée à la publication). C'est la voie la plus rapide vers un retour réel.

**Prochaine révision :** après la suppression de compte, l'inscription et le premier branchement complet à l'API.

## 11. Reste à finir côté Android (version 1.6)

- [x] Bouton « Créer mon compte gratuit, sans paiement » essayé et commité.
- [x] `feature/suppression-compte` fusionnée dans `develop`.
- [ ] Page web de suppression de compte, lien dans Play Console, sécurité des données.
- [ ] Mettre à jour la politique de confidentialité (suppression, paiements conservés, empreinte
      d'e-mail pour l'essai).
- [ ] Déclaration « Identifiant publicitaire » dans Play Console (non confirmée).
- [ ] Déplacer le tag `v1.6` sur la version finale, générer et envoyer le bundle signé.
- [ ] **À étudier, non bloquant : clé de la base perdue ou illisible.** Vérifié dans `DatabaseProvider` et
      `DatabaseKeyProvider` (2026-12-30) : aucun traitement du cas. Si la passphrase (dans les
      `EncryptedSharedPreferences`, clé maître dans l'Android Keystore) ne peut plus être lue ou est régénérée,
      Room ne peut pas ouvrir la base (« file is not a database ») et l'appli risque de planter à l'ouverture, sans
      message ni reprise. Cas rares (`allowBackup=false` limite les restaurations), mais à fort coût pour la
      personne. Piste : comme sur iOS, attraper l'échec, mettre l'ancien fichier de côté, recréer une base neuve
      et afficher une annonce claire. Non modifié ici, à décider avec Audrey (le cas iOS est déjà géré dans
      `ios/`, avec le même message à reprendre).

## 12. Plan de reprise sur Android (PC Windows)

Android et iOS utilisent le code de `:shared`. Les étapes 1 à 4 sont faites et les tests passent (§13).
Une case par étape :

- [x] **1. Lancer `:shared:jvmTest`** (jamais exécuté sur ce code : `MedicalReportTest`, `PhaseSelectionTest`). Corriger
      avant d'aller plus loin.
- [x] **2. Récap médical** (fait et tests passés le 2026-12-31) : mapper `DailyEntryFull` → `ReportDayInput` et `CycleDayEntity` → `ReportCycleDayInput`
      (`date` millis → `LocalDate.toEpochDay()`), appeler `MedicalReportBuilder.build` + `MedicalReportFormatter.format`,
      faire dessiner le `ReportDocument` par `MedicalReportPdfGenerator`, puis supprimer l'ancien
      `data/report/MedicalReportBuilder`, ses libellés et `MedicalReportBuilderTest` (ses cas vivent dans `:shared`).
      Détail dans `CLAUDE.md` § « Shared medical report ».
- [x] **3. Cycle** (fait et tests passés le 2026-12-31) : remplacer `data/cycle/CyclePhaseCalculator` et `CyclePeriodForecaster` par ceux de `:shared`
      (attention : Android est dans `data.cycle`, `:shared` dans `cycle`, les imports changent), garder `shared/testdata/cycle_cases.json` comme référence commune.
- [x] **4. Recette du jour et micronutriments de la phase** (`:shared`, `PhaseSelection`, fait et tests passés le 2026-12-31) :
  - `DailyRecipeSelector.select` → `PhaseSelection.recipeOfDay(recipes.map { it.phase }, phase, date.toEpochDay())`,
    puis `recipes[pick.index]` et `pick.personalized` ;
  - `MicronutrientsForPhase.select` → `PhaseSelection.micronutrients(nutrients.map { it.phase }, phase).map { nutrients[it] }` ;
  - `toRecipePhaseLabel` / `toMicronutrientPhaseLabel` / `matchesPhaseLabel` → `PhaseSelection.label` / `matches` ;
  - supprimer `RecipePhaseMatching.kt`, `MicronutrientPhaseMatching.kt`, `DailyRecipeSelector.kt`,
    `MicronutrientsForPhase.kt` et leurs tests (`DailyRecipeSelectorTest`, `MicronutrientsForPhaseTest` : repris dans
    `PhaseSelectionTest`). `RECIPE_PHASE_ALL` et `MICRONUTRIENT_PHASE_ALL` valent `PhaseSelection.ALL_PHASES`.
- [ ] **5. Release signée** après chaque étape touchant la toolchain ou les dépendances (surcharge R8), puis
      `versionCode` / `versionName` si c'est une mise à jour majeure.
- [ ] **6. Clé de base perdue** (§ 11, dernier point) : **après la publication de la 1.6** (décidé le 2026-12-31).
  - Reprendre sur Android le message iOS validé par Audrey (`BaseReinitialiseeView`), mot pour mot.
  - Ce qui est commun reste commun : textes et suffixe `.illisible-…` dans `:shared`, lus aussi par iOS. La
    détection (Keystore / Trousseau, SQLCipher), l'écran et le drapeau « à annoncer » restent propres à chaque appli.
  - Ne repartir de zéro que si la clé est illisible ou si SQLCipher répond « ce n'est pas une base » ; toute autre
    erreur (migration, disque plein) reste une erreur.
  - Parades : réessayer au lancement suivant avant de conclure ; ne jamais supprimer l'ancien fichier ; ne recréer le
    coffre de la clé qu'après deux échecs, avec une copie du fichier de préférences ; effacer les fichiers mis de
    côté à la suppression du compte ; afficher l'annonce avant l'invitation du cycle.
  - Limites : données non récupérées ; panne du Keystore non reproductible (simulée avec une mauvaise clé) ; une base
    abîmée serait aussi mise de côté ; vérifier la compilation iOS sur le Mac.

**Fonctionnement côté iOS à connaître** (pour garder les deux alignées) :
- « Pour toi » lit la vraie saisie du jour (`SaisieDuJourRepository`). `isEmotionallyDifficultDay` vaut toujours
  « faux » : aucune des deux appli ne l'écrit à la saisie (question ouverte §9).
- Un média, une recette ou un micronutriment **premium sans accès** ouvre l'écran Premium dès le toucher sur iOS ;
  Android laisse le serveur répondre 403 pour les médias. À aligner si l'on veut le même comportement.
- Un contenu recommandé absent du catalogue est ignoré sans message, comme `RecommendationLauncher`.

## 13. Passation PC → Mac (2026-12-31)

**Fait sur le PC**

- Branches : `feature/android-project` (PC), `feature/ios-projet` (Mac), `develop` en référence testée, `master` en
  production. Règles dans `CLAUDE.md` § « Branches ».
- Étape 2 du §12 : Android utilise le récap médical de `:shared` (`MedicalReportMapper`, générateur PDF réduit à la
  mise en page, ancien modèle et ancien calcul supprimés).
- Étapes 3 et 4 du §12 : Android utilise le calcul du cycle et le choix des contenus par phase de `:shared`. Les
  copies Android et leurs tests sont supprimés. `RecipeOfDay` reste dans l'appli (`data.recipe`).
- Aperçu du récap avant partage ou enregistrement (`ReportPreviewActivity`), comme `ApercuRecapView` sur iOS. Fait, à
  essayer sur téléphone. Contrairement aux PDF de contenu, les captures d'écran n'y sont pas bloquées.

**Problème corrigé, à retenir** : `:shared` déclarait 12 classes de même nom et même package (`data.report`) que
l'appli Android. `assembleDebug` passait sans rien signaler, et `:shared:jvmTest` ne pouvait pas le voir. Avant
d'ajouter dans `:shared` une classe qui existe déjà dans `appli/app`, remplacer la version Android **dans le même
travail**, ou changer de nom ou de package. Un changement dans `:shared` n'est « testé » qu'après les tests des
deux applis.

**À faire sur le Mac après récupération de `develop`**

1. `git checkout develop && git pull`, puis fusionner `develop` dans `feature/ios-projet`.
2. Lancer `:shared:jvmTest` et les tests iOS. Les étapes 2 à 4 n'ont pas modifié `:shared` : un échec viendrait
   d'ailleurs.

**Côté PC, ensuite** : vérifications sur téléphone, release signée, puis release 1.6.

**Ajouts après la passation**

- `femsante-api` (sur `main`) : commande `php artisan account:delete <adresse>` pour une demande de suppression reçue par
  e-mail. Vérifier que le message vient de l'adresse du compte. Elle partage l'effacement de l'application
  (`AccountEraser`), qui supprime maintenant aussi les commandes expirées et annulées.
- **En attente d'Audrey** (consignes : `docs/consignes-audrey-confidentialite.md`) : le lien de la page de suppression et
  la politique de confidentialité en PDF. À sa réponse : remplacer `Politiques de confidentialité.pdf` dans les assets,
  tester, fusionner `develop` dans `master`, déplacer le tag `v1.6`, envoyer le bundle signé.
- À lui fournir : l'hébergeur du serveur (nom, adresse, pays).

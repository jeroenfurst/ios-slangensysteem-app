# Slangenwissel

Een kleine, volledig offline iOS-app voor coaches van Nederlandse U8-, U10- en U12-basketbalteams. Maak één team aan, vink aanwezige spelers aan, pas zo nodig hun volgorde aan en bekijk meteen de acht officiële wisselperiodes. In wedstrijdmodus zie je de huidige vijf spelers en bij elke overgang wie erin en eruit gaat.

This application is not an official product of the Nederlandse Basketball Bond.

## Stand van de MVP

- Native SwiftUI-app voor iPhone, met een schaalbare iPad-weergave; iOS 17 of nieuwer.
- SwiftData bewaart team, spelers en wedstrijdsnapshots uitsluitend op het toestel. Er is geen backend, login, analytics, tracking, advertentie-SDK of externe dependency.
- Ondersteunt de officiële NBB-tabellen voor **6 t/m 12 spelers**. Voor andere aantallen maakt de app geen zelfbedacht schema.
- Het schema toont alle acht periodes, vijf spelers per periode en de speeltijd in periodes en minuten. Eerdere wedstrijden zijn lokaal te openen.

## Officiële bron en regels

De patronen in [`SnakePatterns.swift`](SnakeCoach/Domain/SnakePatterns.swift) zijn overgenomen uit het [NBB-document “Wisseltechniek U8-U10-U12”](https://basketball.nl/app/uploads/2025/06/NBBwisselschemaminiU8U10U12-1.pdf), waarnaar de [NBB-documentenpagina voor seizoen 2026-2027](https://basketball.nl/kennishub/competitiezaken/documenten-en-formulieren/) verwijst. Het PDF zelf vermeldt geen seizoensnummer; het bestand staat in de map `2025/06`. De X-vakjes zijn per spelerpositie en per periode uitgelezen. De onafhankelijke testfixture in `SnakeCoachTests/Fixtures/official-patterns.json` bevat de kolomtoewijzingen uit hetzelfde PDF.

De NBB beschrijft [acht periodes van vier minuten](https://basketball.nl/kennishub/competitiezaken/aangepaste-regels-u8-u10-u12/), wissels tussen de periodes en een blessure-uitzondering. Deze MVP maakt het schema vóór de wedstrijd. Een blessure tijdens een periode vraagt om toepassing van de actuele NBB-regel door de coach; de app herschrijft het officiële raster niet automatisch.

Controleer vóór een nieuw seizoen of de NBB de gelinkte PDF heeft vervangen. Bij wijziging moeten de patroondata én fixture samen tegen de nieuwe primaire bron worden herzien.

## Architectuur

`SnakeRotationEngine` is een pure domain service zonder SwiftUI of SwiftData. `SnakePatterns` bevat de vaste officiële rasters. `Team`, `Player` en `Game` zijn lokale SwiftData-modellen. Een `GameSnapshot` bewaart namen en rotatie zoals die bij het maken van de wedstrijd waren; latere wijzigingen in het team veranderen oude wedstrijden niet. De UI bestaat uit home, teambeheer, wedstrijdvoorbereiding, schema en wedstrijdmodus.

Er is bewust geen cloud, account of netwerkrecht. De app kan daardoor volledig zonder internet werken. De App Store-privacyverklaring kan uitgaan van uitsluitend lokaal verwerkte gegevens, mits later geen netwerkfunctionaliteit wordt toegevoegd.

## Lokaal starten en testen

Vereist: een Mac met stabiele Xcode 27 en de iOS 27-simulator. Open `SnakeCoach.xcodeproj`, kies de gedeelde scheme `SnakeCoach` en druk op Run. Een gratis Personal Team kan voor ontwikkeling op een eigen toestel worden gekozen onder **Signing & Capabilities**; wijzig ook de bundle identifier naar een eigen unieke waarde. Simulator-builds en CI hebben geen signing nodig.

```sh
xcodebuild -resolvePackageDependencies -project SnakeCoach.xcodeproj -scheme SnakeCoach
xcodebuild build -project SnakeCoach.xcodeproj -scheme SnakeCoach -destination 'generic/platform=iOS Simulator' CODE_SIGNING_ALLOWED=NO
xcodebuild test -project SnakeCoach.xcodeproj -scheme SnakeCoach -destination 'platform=iOS Simulator,name=iPhone 17' CODE_SIGNING_ALLOWED=NO
```

De engine-tests controleren voor elk officieel spelersaantal de exacte posities per periode, unieke spelers, 40 spelerperiodes, speeltijd, volgorde en gecontroleerde foutafhandeling. De persistentietest heropent een lokale SwiftData-store.

Na het toevoegen van Swift-bestanden of resources kun je de projectfile verversen met `python3 tools/generate_xcode_project.py`.

## GitHub Actions

`ci.yml` draait op push naar `main` en iedere pull request: Xcode 27 selecteren, dependencies resolven, unsigned simulator-build en unit-tests. `release.yml` start uitsluitend bij tags `v*`; die maakt een ondertekend archive, exporteert een IPA en uploadt deze naar App Store Connect voor TestFlight. Er is geen automatische productiepublicatie.

De release vereist een betaald Apple Developer Program-lidmaatschap, een App Store Connect-apprecord en een distributiecertificaat/provisioning profile voor de eigen bundle ID. Stel in GitHub de repositoryvariabele `APP_BUNDLE_ID` in en voeg deze **Secrets** toe:

| Secret | Inhoud |
| --- | --- |
| `APPLE_TEAM_ID` | Apple Developer Team ID |
| `APPLE_PROVISIONING_PROFILE_NAME` | Naam van het App Store-distributieprofiel |
| `APPLE_PROVISIONING_PROFILE_BASE64` | Base64 van het `.mobileprovision`-bestand |
| `APPLE_CERTIFICATE_P12_BASE64` | Base64 van het distributiecertificaat met private sleutel |
| `APPLE_CERTIFICATE_PASSWORD` | Wachtwoord van de `.p12` |
| `KEYCHAIN_PASSWORD` | Een willekeurig sterk tijdelijk keychain-wachtwoord |
| `APP_STORE_CONNECT_KEY_ID` | App Store Connect API Key ID |
| `APP_STORE_CONNECT_ISSUER_ID` | App Store Connect Issuer ID |
| `APP_STORE_CONNECT_PRIVATE_KEY` | Volledige inhoud van de `.p8`-sleutel |

Gebruik voor `APP_BUNDLE_ID` dezelfde identifier als in het App Store Connect-apprecord en het provisioning profile. Certificaten en sleutels horen nooit in Git. Maak na succesvolle CI een tag zoals `v0.1.0` en push deze naar GitHub om de TestFlight-pipeline te starten. Controleer daarna in App Store Connect de verwerking en wijs de build aan testers toe.

## Verificatie

De app is op de GitHub-hosted Xcode 27-runner als iOS-simulator-app gebouwd. Alle vier unit-tests zijn geslaagd, inclusief een test die een SwiftData-store opnieuw opent. Deze repository is op Windows opgesteld; een handmatige UI-controle op een fysieke iPhone en de ondertekende TestFlight-export vereisen nog de eigen Apple Developer-configuratie.

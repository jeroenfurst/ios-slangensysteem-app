# Slangenwissel

<img src="Resources/Assets.xcassets/AppIcon.appiconset/AppIcon.png" width="96" alt="Slangenwissel-icoon" align="right">

Een kleine, volledig offline iOS-app voor coaches van Nederlandse U8-, U10- en U12-basketbalteams. Maak je team aan, vink de aanwezige spelers aan, zet ze in volgorde en je ziet meteen het officiële NBB-wisselschema voor de acht achtsten. Tijdens de wedstrijd swipe je per achtste door de opstellingen, met wie erin en eruit gaat.

This application is not an official product of the Nederlandse Basketball Bond.

## Functies

- **Team en spelers**: naam, optioneel shirtnummer, vaste volgorde, actief/inactief. Alles wordt lokaal op het toestel bewaard (SwiftData).
- **Nieuwe wedstrijd**: optioneel tegenstander en datum/tijd, aanwezigheid, volgorde voor deze wedstrijd. Ondersteunt de officiële NBB-tabellen voor **6 t/m 12 spelers**; voor andere aantallen maakt de app geen zelfbedacht schema.
- **Opstelling**: raster met kwart- en helftindeling zoals op het NBB-formulier, of per achtste, plus speeltijd (beurten en minuten).
- **Wedstrijdmodus**: grote startknop, daarna één pagina per achtste. Swipe heen en terug of tik op de bolletjes, met per overgang wie erin en eruit gaat.
- **Blessurewissel** (bescheiden icoon): vervang een geblesseerde speler voor de rest van die achtste. De app stelt de eerstvolgende voor: de bankspeler die volgens het schema het eerst weer speelt. Het schema voor de volgende achtsten verandert niet.
- **Beoordeling**: na de laatste achtste geef je de opstelling 1–5 sterren en een notitie. Je kunt dit overslaan of later aanpassen.
- **Wedstrijden beheren**: verwijderen via het menu van een wedstrijd of door een wedstrijd ingedrukt te houden. Een afgeronde wedstrijd is alleen-lezen tot je hem heropent; de beoordeling geef je één keer bij het afronden.
- **Gratis en Premium**: gratis bewaar je maximaal 3 wedstrijden. **Slangenwissel Premium** (eenmalige in-app aankoop, geen abonnement) geeft onbeperkt wedstrijden, een spelersniveau van 1 tot 5 sterren en automatisch opstellen: *hele wedstrijd in balans*, *sterk beginnen* of *sterk eindigen*. De app zoekt dan exact de beste verdeling van spelers over de rijen van het NBB-schema; het schema zelf verandert niet.
- Nederlands en Engels, donkere modus, iPhone en iPad (iOS 17+).

## Officiële bron en regels

De patronen in [`SnakePatterns.swift`](Sources/Domain/SnakePatterns.swift) komen uit het [NBB-document "Wisseltechniek U8-U10-U12"](https://basketball.nl/app/uploads/2025/06/NBBwisselschemaminiU8U10U12-1.pdf), waarnaar de [NBB-documentenpagina voor 2026-2027](https://basketball.nl/kennishub/competitiezaken/documenten-en-formulieren/) verwijst. De onafhankelijke fixture `Tests/Domain/Fixtures/official-patterns.json` bevat de kolomtoewijzingen uit hetzelfde PDF. Zowel de Swift-tests als `scripts/verify_structure.py` controleren dat beide gelijk zijn.

De NBB beschrijft [acht periodes van vier minuten](https://basketball.nl/kennishub/competitiezaken/aangepaste-regels-u8-u10-u12/) met wissels tussen de periodes en een uitzondering bij blessures. Pas bij een blessure de actuele NBB-regel toe; de app helpt alleen bij het kiezen van de invaller. Controleer vóór een nieuw seizoen of de NBB het PDF heeft vervangen.

## Opbouw

Dezelfde opzet als FamilyFlow:

```
Package.swift            SlangenwisselDomain: Sources/Domain + Tests/Domain (Swift Testing)
Sources/Domain/          Schema-engine, NBB-patronen, blessurewissel, beoordeling (alleen Foundation)
Sources/Persistence/     SwiftData-modellen (Team, Player, Game) en AppStore
Sources/UI/              SwiftUI-schermen, Theme.swift (kleuren, kaarten, logo, sterren)
Tests/Integration/       XCTest in de app: SwiftData heropenen, nieuwe velden
Tests/UI/                XCUITest: team → spelers → opstelling → swipen → beoordeling
Resources/               Assets (icoon, logo, kleuren), Localizable.strings (gegenereerd), PrivacyInfo
Config/                  Base.xcconfig (+ eigen Local.xcconfig, genegeerd), Info.plist (gegenereerd)
scripts/                 generate_project.py, generate_assets.py, localizations.py, verify_structure.py, ci/
docs/                    DESIGN.md, CI-CD.md, RELEASE.md
```

Een `GameSnapshot` bewaart namen en rotatie zoals ze bij het maken van de wedstrijd waren; latere teamwijzigingen veranderen oude wedstrijden niet. Er is bewust geen cloud, account of netwerktoegang. Logo en kleuren staan in [`docs/DESIGN.md`](docs/DESIGN.md).

## Ontwikkelen op Windows

Swift en Xcode draaien alleen op macOS, dus CI bouwt en test. Lokaal:

```powershell
python scripts/generate_project.py
```

```powershell
python scripts/verify_structure.py
```

```powershell
python -m unittest discover -s scripts/ci/tests -v
```

Strings wijzig je in `scripts/localizations.py`, kleuren en logo in `scripts/generate_assets.py`. Draai daarna het bijbehorende script.

## Op een Mac

Maak `Config/Local.xcconfig` met je eigen `APP_BUNDLE_IDENTIFIER` en `DEVELOPMENT_TEAM`, open `Slangenwissel.xcodeproj` en kies de scheme `Slangenwissel`. Een gratis Personal Team volstaat voor je eigen iPhone. Simulator-builds hebben geen signing nodig.

## GitHub Actions

Zie [`docs/CI-CD.md`](docs/CI-CD.md). Kort: een Linux-preflight, daarna één macOS-simulatorjob (domeintests, integratietests, UI-test) op standaard GitHub-runners, die voor een publieke repository gratis zijn. TestFlight-uploads gaan alleen handmatig vanaf `main`, na expliciete activering. Handmatige tests op een iPhone staan in [`docs/RELEASE.md`](docs/RELEASE.md).

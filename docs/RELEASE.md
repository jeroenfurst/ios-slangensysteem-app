# Handmatige tests en TestFlight

CI bouwt de app en draait de domeintests (Swift Testing), de persistentietests (XCTest) en één UI-flowtest op een simulator. Wat CI niet afdekt, test je op een echte iPhone met een TestFlight-build.

## Handmatige test per release

1. **Eerste start**: lege app → logo en "Maak je team aan" → team aanmaken. Launch screen toont het logo op de warme achtergrond.
2. **Spelers**: voeg 8 spelers toe, een paar met shirtnummer. Sleep de volgorde, zet er één op inactief, verwijder er één. Sluit de app geforceerd en open opnieuw: alles is bewaard.
3. **Nieuwe wedstrijd**: vul tegenstander en datum/tijd in (en een keer niet). Vink spelers af tot 5 en tot 13 (knop uitgeschakeld met uitleg), daarna 6–12. Pas de volgorde aan en maak de opstelling.
4. **Schema**: controleer het raster tegen het NBB-PDF voor dat aantal spelers (kwartkoppen, bolletjes) en de speeltijd. Wissel naar "Per achtste".
5. **Wedstrijdmodus**: Start wedstrijd → swipe heen en terug door alle 8 achtsten, tik op de bolletjes, gebruik Vorige/Volgende. Erin/eruit klopt per overgang. Sluit tussentijds: de knop wordt "Verder met wedstrijd" en de huidige achtste blijft bewaard.
6. **Blessure**: in een achtste via het kleine icoon een speler vervangen. De eerstvolgende staat bovenaan en is voorgeselecteerd. Controleer de melding op de pagina, het verband-icoon in het raster, de erin/eruit van de volgende achtste, en "Ongedaan maken".
7. **Beoordeling**: na achtste 8 "Wedstrijd afronden" → opslaan kan pas met minstens 1 ster. Notitie invullen. Daarna in de lijst sterren zichtbaar; de wedstrijd is nu afgerond en de beoordeling alleen te wijzigen na "Heropenen". Ook een keer "Overslaan".
8. **Weergave**: donkere modus, grootste Dynamic Type, VoiceOver op raster en sterren, iPad in alle oriëntaties, Engelse taal.
9. **Premium** (sandbox via TestFlight, aankopen zijn daar gratis): met 3 wedstrijden opent "Nieuwe wedstrijd" het Premium-scherm. Koop Premium, controleer onbeperkt wedstrijden, spelersniveau in Team beheren, de vier strategieën en de niveaurij onder het schema. Verwijder de app, installeer opnieuw en gebruik "Aankoop herstellen".
10. **Verwijderen en heropenen**: verwijder een wedstrijd via het menu (…) en via ingedrukt houden op de startpagina. Een afgeronde wedstrijd: wedstrijdmodus alleen bladeren, geen blessurewissel of opnieuw afronden; "Heropenen" maakt hem weer actief met behoud van de review.
11. **Update over een vorige build**: installeer de vorige TestFlight-build, maak een wedstrijd, update naar de nieuwe build. De oude wedstrijd opent nog (SwiftData-migratie van nieuwe optionele velden).

## In-app purchase instellen (eenmalig, App Store Connect)

1. **Business → Agreements**: accepteer de *Paid Apps Agreement* en vul bank- en belastinggegevens in. Zonder dit verschijnt het product niet, ook niet in TestFlight.
2. **Apps → Slangenwissel → Monetization → In-App Purchases → +**: type **Non-Consumable**, Reference Name `Slangenwissel Premium`, Product ID **`slangenwissel.premium`** (exact zo, staat in `PremiumStore.swift`).
3. Prijs: kies het prijspunt van €0,99 (of wat je wilt). Voeg een lokalisatie toe (Nederlands en Engels): weergavenaam en korte beschrijving. Voeg een review-screenshot van het Premium-scherm toe.
4. Status wordt *Ready to Submit*. In TestFlight werkt de aankoop dan al (sandbox, gratis). Voor de App Store dien je de in-app purchase samen met de eerste appversie in.

App Privacy blijft "Data Not Collected": aankopen lopen via Apple, de app stuurt zelf niets.

## TestFlight

Zie `docs/CI-CD.md` voor secrets en variabelen. Daarna:

1. Zet na expliciete goedkeuring `IOS_RELEASE_ENABLED=true`.
2. Start **iOS TestFlight** handmatig vanaf `main` met de bevestiging `UPLOAD_TO_TESTFLIGHT`.
3. Een geaccepteerde upload is nog geen verwerkte build: controleer App Store Connect, beantwoord eventuele vragen en wijs testers toe.

App Store-privacy: de app verzamelt geen gegevens en heeft geen netwerktoegang ("Data Not Collected"), zolang er geen netwerkfunctie bijkomt.

## Huidige status

- Windows: structuurverifier, CI-unittests en `git diff --check` geslaagd.
- Swift-compilatie, Swift Testing, XCTest en XCUITest: draaien in CI op de PR. Zie die run voor het resultaat.
- Fysieke iPhone en TestFlight: nog niet uitgevoerd.

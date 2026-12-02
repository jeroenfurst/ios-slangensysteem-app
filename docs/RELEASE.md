# Handmatige tests en TestFlight

CI bouwt de app en draait de domeintests (Swift Testing), de persistentietests (XCTest) en één UI-flowtest op een simulator. Wat CI niet afdekt, test je op een echte iPhone met een TestFlight-build.

## Handmatige test per release

1. **Eerste start**: lege app → logo en "Maak je team aan" → team aanmaken. Launch screen toont het logo op de warme achtergrond.
2. **Spelers**: voeg 8 spelers toe, een paar met shirtnummer. Sleep de volgorde, zet er één op inactief, verwijder er één. Sluit de app geforceerd en open opnieuw: alles is bewaard.
3. **Nieuwe wedstrijd**: vul tegenstander en datum/tijd in (en een keer niet). Vink spelers af tot 5 en tot 13 (knop uitgeschakeld met uitleg), daarna 6–12. Pas de volgorde aan en maak de opstelling.
4. **Schema**: controleer het raster tegen het NBB-PDF voor dat aantal spelers (kwartkoppen, bolletjes) en de speeltijd. Wissel naar "Per achtste".
5. **Wedstrijdmodus**: Start wedstrijd → swipe heen en terug door alle 8 achtsten, tik op de bolletjes, gebruik Vorige/Volgende. Erin/eruit klopt per overgang. Sluit tussentijds: de knop wordt "Verder met wedstrijd" en de huidige achtste blijft bewaard.
6. **Blessure**: in een achtste via het kleine icoon een speler vervangen. De eerstvolgende staat bovenaan en is voorgeselecteerd. Controleer de melding op de pagina, het verband-icoon in het raster, de erin/eruit van de volgende achtste, en "Ongedaan maken".
7. **Beoordeling**: na achtste 8 "Wedstrijd afronden" → opslaan kan pas met minstens 1 ster. Notitie invullen. Daarna in de lijst sterren zichtbaar; beoordeling wijzigen via het schema. Ook een keer "Overslaan".
8. **Weergave**: donkere modus, grootste Dynamic Type, VoiceOver op raster en sterren, iPad in alle oriëntaties, Engelse taal.
9. **Update over een vorige build**: installeer de vorige TestFlight-build, maak een wedstrijd, update naar de nieuwe build. De oude wedstrijd opent nog (SwiftData-migratie van nieuwe optionele velden).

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

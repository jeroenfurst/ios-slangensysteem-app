# Design: logo en kleuren

## Logo

![App-icoon](../Resources/Assets.xcassets/AppIcon.appiconset/AppIcon.png)

Een oranje basketbal met een crèmekleurige slang in de vorm van een S. De S staat voor de **slangenwissel**: in het NBB-schema slingeren de X-jes als een slang door de acht achtsten. De slang heeft een navy contour, zodat hij ook op een klein homescreen-icoon leesbaar blijft. Het oog geeft net genoeg karakter voor een jeugdteam, zonder kinderachtig te worden.

- **App-icoon**: navy achtergrond, opaak 1024×1024 (eis van App Store Connect).
- **BrandMark**: dezelfde bal, transparant en strak bijgesneden. Te zien op het lege startscherm, bij het aanmaken van een team, in de header van het team en op het launch screen.

Beide worden gegenereerd door `scripts/generate_assets.py` (alleen de Python-standaardbibliotheek, deterministisch). Wijzig vorm of kleur daar en draai het script opnieuw; bewerk de PNG's niet met de hand.

## Kleuren

Elke kleur is een color set met een lichte en een donkere variant. In code: `Color.brandInk` enzovoort (`Sources/UI/Theme.swift`).

| Naam | Licht | Donker | Gebruik |
| --- | --- | --- | --- |
| AccentColor | `#D9531E` | `#FF7A3D` | Hoofdknoppen, selectie, "speelt"-bolletjes (globale tint) |
| BrandInk | `#14263D` | `#E7EDF5` | Tekst, namen, shirtnummer-tegels |
| BrandNight | `#14263D` | `#0B1626` | Teamheader en wedstrijdmodus, in beide modi donker |
| BrandBackground | `#FBF4EA` | `#0F1C2E` | Achtergrond van alle schermen (warme parketvloer) |
| BrandSurface | `#FFFFFF` | `#18293F` | Kaarten |
| BrandIn | `#1F8A57` | `#43C98B` | Speler erin |
| BrandOut | `#C2412F` | `#FF7466` | Speler eruit, blessure |
| BrandStar | `#E9A100` | `#FFC233` | Sterren bij de beoordeling |

Het oranje van de knoppen (`#D9531E`) is iets donkerder dan het oranje van de bal. Zo houdt witte knoptekst genoeg contrast voor vette tekst.

## Schermen

- **Kaarten** (`brandCard()`): wit op de warme achtergrond, afgeronde hoeken van 20 pt en een zachte schaduw.
- **Wedstrijdmodus** is altijd donker (navy). In een sporthal met tl-licht lees je dat het snelst, en het onderscheidt de wedstrijd duidelijk van de voorbereiding. Per achtste een pagina; je swipet of tikt op de acht bolletjes, die per kwart in paren staan zoals op het NBB-formulier.
- **Blessurewissel** is een klein icoon linksboven in de wedstrijdmodus, omdat het zelden voorkomt.
- **Shirtnummers** staan op een navy tegel, zoals een rugnummer.
- Kwart- en helftindeling (Kw. 1–4, 1ste/2de helft) volgt het NBB-formulier, zodat coaches het papieren schema herkennen.

## Toegankelijkheid

Knoppen zijn minstens 44 pt hoog. Sterren zijn met VoiceOver in te stellen (veeg omhoog/omlaag). Elke cel van het schema heeft een label zoals "Speler 3, achtste 5: rust". Controleer bij wijzigingen Dynamic Type op de grootste stand en de donkere modus.

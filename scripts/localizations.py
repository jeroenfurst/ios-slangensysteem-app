"""Single source of Dutch and English strings. Edit ROWS, then run: python scripts/localizations.py

Format: key|nl|en. Keep %d / %@ identical in both languages; verify_structure.py checks this.
"""
from pathlib import Path
import json

ROOT = Path(__file__).resolve().parents[1]
ROWS = '''
app.name|Slangenwissel|Snake Rotation
ok|OK|OK
cancel|Annuleer|Cancel
save|Bewaar|Save
close|Sluit|Close
next|Volgende|Next
back|Terug|Back
storage.failed|Opslag niet beschikbaar|Storage unavailable
storage.retry|Sluit de app en open hem opnieuw. Je gegevens worden niet gewist.|Close and reopen the app. Your data will not be erased.
home.empty.title|Maak je team aan|Create your team
home.empty.detail|Voeg je spelers toe en maak daarna in een paar tikken een slangenwissel volgens het NBB-schema.|Add your players, then create an NBB snake rotation in a few taps.
home.activePlayers|%d actieve spelers|%d active players
games.previous|Wedstrijden|Games
team.new|Nieuw team|New team
team.section|Team|Team
team.name|Teamnaam|Team name
team.create|Maak team|Create team
team.create.help|Daarna voeg je spelers toe en stel je hun vaste volgorde in. Alles blijft op deze iPhone.|Next you add players and set their default order. Everything stays on this iPhone.
team.manage|Team beheren|Manage team
team.players.count|Spelers (%d)|Players (%d)
team.players.help|Sleep spelers in de gewenste standaardvolgorde. Tik op een speler om te wijzigen of inactief te maken. Spelers worden alleen op dit toestel bewaard.|Drag players into the default order. Tap a player to edit or deactivate. Players are stored on this device only.
player.add|Speler toevoegen|Add player
player.edit|Speler wijzigen|Edit player
player.name|Naam|Name
player.jersey|Shirtnummer (optioneel)|Shirt number (optional)
player.active|Actief|Active
player.inactive|Inactief|Inactive
player.a11y.jersey|%@, shirtnummer %@|%@, shirt number %@
game.new|Nieuwe wedstrijd|New game
game.attendance|Wie zijn er vandaag?|Who is here today?
game.attendance.title|Aanwezig|Attendance
game.attendance.help|Alle actieve spelers zijn standaard geselecteerd.|All active players are selected by default.
game.noPlayers|Voeg eerst spelers toe via Team beheren.|Add players first in Manage team.
game.order.title|Volgorde|Order
game.order.help|De volgorde bepaalt welke speler op welke rij van het officiële NBB-schema staat. Alleen deze wedstrijd verandert.|The order decides which player takes which row of the official NBB schedule. Only this game changes.
game.available|%d spelers aanwezig|%d players present
game.supportedCounts|Het officiële NBB-schema ondersteunt 6 t/m 12 spelers.|The official NBB schedule supports 6 to 12 players.
game.generate|Maak opstelling|Create line-up
game.error.title|Schema niet gemaakt|Schedule not created
game.start|Start wedstrijd|Start game
game.resume|Verder met wedstrijd|Resume game
game.view|Wedstrijd bekijken|View game
game.finish|Wedstrijd afronden|Finish game
match.details|Wedstrijd (optioneel)|Game (optional)
match.details.help|Tegenstander en tijdstip helpen je wedstrijden later terug te vinden.|Opponent and time help you find games later.
match.details.edit|Wedstrijdgegevens wijzigen|Edit game details
match.opponent|Tegenstander|Opponent
match.hasDate|Datum en tijd|Date and time
match.date|Aanvang|Tip-off
match.versus|%@ – %@|%@ – %@
rotation.title|Opstelling|Line-up
rotation.view|Weergave|View
rotation.grid|Schema|Grid
rotation.perPeriod|Per achtste|Per period
rotation.format|8 achtsten van 4 minuten|8 periods of 4 minutes
rotation.player|Speler|Player
rotation.plays|speelt|plays
rotation.rests|rust|rests
rotation.cell.a11y|%@, achtste %d: %@|%@, period %d: %@
rotation.playingTime|Speeltijd|Playing time
rotation.playingTime.help|Beurten volgens het officiële NBB-schema.|Turns according to the official NBB schedule.
rotation.turns|%d beurten · %d min|%d turns · %d min
rotation.unreadable|Wedstrijd kan niet worden gelezen|Game cannot be read
period.short|Achtste %d|Period %d
period.ofEight|Achtste %d van 8|Period %d of 8
period.quarterHalf|Kwart %d · helft %d|Quarter %d · half %d
quarter.short|Kw. %d|Q%d
period.previous|Vorige achtste|Previous period
period.next|Volgende achtste|Next period
change.in|Erin|In
change.out|Eruit|Out
change.none|Geen|None
change.start|Startopstelling|Starting line-up
injury.button|Blessurewissel|Injury substitution
injury.title|Blessure in achtste %d|Injury in period %d
injury.who|Wie is geblesseerd?|Who is injured?
injury.replacement|Wie valt in?|Who comes in?
injury.next|eerstvolgende|next up
injury.noBench|Er zitten geen spelers op de bank.|There are no players on the bench.
injury.help|De eerstvolgende is de bankspeler die volgens het schema het eerst weer speelt. De wissel geldt alleen voor deze achtste; het schema daarna verandert niet. Pas de actuele NBB-regel toe.|Next up is the bench player who is scheduled to play soonest. The substitution only applies to this period; the schedule after it does not change. Apply the current NBB rule.
injury.confirm|Wissel|Substitute
injury.applied|%@ valt in voor %@|%@ replaces %@
injury.undo|Ongedaan maken|Undo
review.title|Beoordeling|Review
review.question|Hoe vond je deze opstelling?|How did this line-up work?
review.note|Notitie|Note
review.note.placeholder|Wat ging goed, wat kan beter?|What went well, what could be better?
review.note.help|Alleen voor jezelf, bewaard op dit toestel.|Just for you, stored on this device.
review.skip|Overslaan|Skip
review.stars.a11y|%d van 5 sterren|%d of 5 stars
error.unsupportedPlayerCount|Voor %d spelers publiceert de NBB geen schema. Kies 6 t/m 12 aanwezige spelers.|The NBB publishes no schedule for %d players. Choose 6 to 12 players.
error.invalidPeriodCount|Het officiële schema bestaat uit precies 8 achtsten.|The official schedule has exactly 8 periods.
error.duplicatePlayer|Een speler staat dubbel in de wedstrijdvolgorde.|A player appears twice in the game order.
error.invalidOfficialPattern|Het officiële wisselschema kon niet worden geladen.|The official rotation could not be loaded.
'''

values = {"nl": {}, "en": {}}
for row in ROWS.strip().splitlines():
    key, nl, en = row.split("|")
    assert key not in values["nl"], key
    values["nl"][key] = nl
    values["en"][key] = en
for lang, entries in values.items():
    target = ROOT / "Resources" / f"{lang}.lproj" / "Localizable.strings"
    target.parent.mkdir(parents=True, exist_ok=True)
    target.write_text("\n".join(f'{json.dumps(key, ensure_ascii=False)} = {json.dumps(value, ensure_ascii=False)};'
                                for key, value in sorted(entries.items())) + "\n", encoding="utf-8", newline="\n")
print(f"Generated {len(values['nl'])} keys in Dutch and English")

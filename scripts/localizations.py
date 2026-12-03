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
premium.title|Slangenwissel Premium|Slangenwissel Premium
premium.badge|Premium|Premium
premium.feature.games|Onbeperkt wedstrijden bewaren|Keep unlimited games
premium.feature.skills|Spelersniveau van 1 tot 5 sterren|Player skill from 1 to 5 stars
premium.feature.strategies|Automatisch opstellen: hele wedstrijd in balans, sterk beginnen of sterk eindigen|Automatic line-ups: balanced all game, strong start or strong finish
premium.owned|Je hebt Premium. Bedankt!|You have Premium. Thank you!
premium.buy|Ontgrendel voor %@|Unlock for %@
premium.unavailable|Premium is nu niet beschikbaar|Premium is not available right now
premium.restore|Aankoop herstellen|Restore purchase
premium.footnote|Eenmalige aankoop, geen abonnement. Werkt op al je apparaten met hetzelfde Apple-account. Alles blijft offline op je toestel.|One-time purchase, no subscription. Works on all your devices with the same Apple Account. Everything stays offline on your device.
premium.reason.gameLimit|De gratis versie bewaart %d wedstrijden. Verwijder een oude wedstrijd of ontgrendel Premium.|The free version keeps %d games. Delete an old game or unlock Premium.
premium.reason.skills|Geef spelers een niveau en laat de app de opstelling in balans brengen.|Give players a skill level and let the app balance the line-up.
premium.reason.strategy|Automatisch opstellen werkt met het spelersniveau en is onderdeel van Premium.|Automatic line-ups use player skill and are part of Premium.
premium.reason.info|Steun de app en krijg meer mogelijkheden.|Support the app and get more options.
premium.error.unverified|De aankoop kon niet worden geverifieerd. Probeer het opnieuw of herstel je aankoop.|The purchase could not be verified. Try again or restore your purchase.
error.title|Dat lukte niet|Something went wrong
home.freeCount|%d van %d gratis|%d of %d free
games.all|Alle wedstrijden (%d)|All games (%d)
games.delete.hint|Houd een wedstrijd ingedrukt om hem te verwijderen.|Touch and hold a game to delete it.
game.delete|Verwijder wedstrijd|Delete game
game.delete.title|Wedstrijd verwijderen?|Delete game?
game.delete.message|De opstelling, wissels en beoordeling worden van dit toestel verwijderd. Dit kan niet ongedaan worden gemaakt.|The line-up, substitutions and review are removed from this device. This cannot be undone.
game.actions|Wedstrijdacties|Game actions
game.locked|Afgerond|Finished
game.reopen|Heropenen|Reopen
game.reopen.title|Wedstrijd heropenen?|Reopen game?
game.reopen.message|Je kunt dan weer wisselen en de wedstrijd opnieuw afronden. Je beoordeling blijft bewaard en kun je bij het afronden aanpassen.|You can then substitute and finish the game again. Your review is kept and can be changed when finishing.
rotation.strength|Niveau|Skill
player.skill|Niveau|Skill
player.skill.clear|Wis|Clear
player.skill.help|Alleen voor jou, om automatisch een gebalanceerde opstelling te maken. Zonder niveau telt een speler als gemiddeld (3).|Just for you, to create balanced line-ups automatically. Without a level a player counts as average (3).
player.skill.a11y|Niveau %d van 5|Skill %d of 5
strategy.title|Opstelling|Line-up
strategy.working|Beste opstelling zoeken…|Finding the best line-up…
strategy.custom|Eigen volgorde|Own order
strategy.balanced|Hele wedstrijd in balans|Balanced all game
strategy.strongStart|Sterk beginnen|Strong start
strategy.strongFinish|Sterk eindigen|Strong finish
strategy.help.free|Sleep spelers in je eigen volgorde. Met Premium kan de app ook automatisch opstellen op basis van spelersniveau.|Drag players into your own order. With Premium the app can also build the line-up from player skill.
strategy.help.custom|De volgorde bepaalt welke speler op welke rij van het officiële NBB-schema staat. Alleen deze wedstrijd verandert.|The order decides which player takes which row of the official NBB schedule. Only this game changes.
strategy.help.balanced|Het totale niveau op het veld is in elke achtste zo gelijk mogelijk. Het NBB-schema zelf verandert niet; je kunt daarna nog slepen.|Total skill on court is as equal as possible in every period. The NBB schedule itself does not change; you can still drag afterwards.
strategy.help.strongStart|Het sterkste vijftal staat in achtste 1 en 2, de rest zo gelijk mogelijk. Het NBB-schema zelf verandert niet.|The strongest five play periods 1 and 2, the rest as equal as possible. The NBB schedule itself does not change.
strategy.help.strongFinish|Het sterkste vijftal staat in achtste 7 en 8, de rest zo gelijk mogelijk. Het NBB-schema zelf verandert niet.|The strongest five play periods 7 and 8, the rest as equal as possible. The NBB schedule itself does not change.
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

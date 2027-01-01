-- Menu language. English strings are the keys; German is looked up when drawing.
local L = {current = "en", style = "ps5"}

local raw = [==[
Profiles|Profile
Buttons|Tasten
Hold actions|Halteaktionen
Combos|Kombos
Macros|Makros
Sticks|Sticks
Stick assist|Stick-Assistent
Triggers|Trigger
Touchpad|Touchpad
Gyro|Gyro
Lights & rumble|Licht & Vibration
Crosshair|Fadenkreuz
Global combos|Globale Kombos
Keyboard|Tastatur
Settings|Einstellungen
Controller test|Controller-Test
THIS PROFILE|DIESES PROFIL
ALL PROFILES|ALLE PROFILE
All profiles|Alle Profile
Language / Sprache|Sprache / Language
Button prompts|Tastensymbole
Generic|Neutral
Which button pictures and names the menu shows.|Welche Tastenbilder und -namen das Menü zeigt.
Unchanged|Unverändert
No key yet|Noch keine Taste
On-screen keyboard|Bildschirmtastatur
Show / hide crosshair|Fadenkreuz ein/aus
Wheel up|Mausrad hoch
Wheel down|Mausrad runter
Missing macro|Makro fehlt
Disabled|Deaktiviert
next|nächstes
previous|vorheriges
Press a key on the keyboard|Drücke eine Taste auf der Tastatur
Waiting for the keyboard. Press Circle to cancel.|Warte auf die Tastatur. Kreis bricht ab.
Press it on the keyboard|Auf der Tastatur drücken
Choose a key|Taste wählen
Controller button|Controller-Taste
Keyboard key or shortcut|Tastaturtaste oder Kürzel
Mouse button|Maustaste
Mouse wheel|Mausrad
Macro|Makro
Switch profile|Profil wechseln
What should it do?|Was soll passieren?
Left|Links
Right|Rechts
Middle|Mitte
Button 4|Taste 4
Button 5|Taste 5
left|links
right|rechts
middle|Mitte
Record a macro on the Macros tab first.|Nimm zuerst unter Makros ein Makro auf.
Next profile|Nächstes Profil
Previous profile|Vorheriges Profil
Switch to|Wechseln zu
Profile switch mode|Art des Profilwechsels
Switch permanently|Dauerhaft wechseln
Change the active profile until another switch.|Wechselt das Profil bis zum nächsten Wechsel.
Temporary (while held)|Vorübergehend (beim Halten)
Use the selected profile only while this button is held.|Nutzt das Profil nur, solange die Taste gehalten wird.
Action|Aktion
Choose what this input does.|Lege fest, was diese Eingabe macht.
Add another key|Weitere Taste hinzufügen
Builds a shortcut such as Ctrl + Shift + Esc. Add modifiers first.|Für Kürzel wie Strg + Umschalt + Esc. Zuerst die Zusatztasten.
Turbo|Turbo
Repeats while held. Speed is set under Lights & rumble.|Wiederholt beim Halten. Tempo unter Licht & Vibration.
Toggle|Umschalten
Press once to hold, press again to release.|Einmal drücken hält, erneut drücken löst.
Shift action|Shift-Aktion
None|Keine
A second action used while the shift button is held. Pick the shift button on the Buttons tab.|Zweite Aktion, solange die Shift-Taste gehalten wird. Shift-Taste unter Tasten.
Reset|Zurücksetzen
Restore the normal behaviour.|Normales Verhalten wiederherstellen.
Name|Name
space|Leer
Recording macro|Makro-Aufnahme
Play it on the controller or keyboard. Press PS to stop.|Spiele es am Controller oder an der Tastatur. PS beendet.
Nothing was pressed, so no macro was saved.|Nichts gedrückt, kein Makro gespeichert.
Hold the combo|Kombo halten
Hold two or more buttons, then let go.|Zwei oder mehr Tasten halten, dann loslassen.
A combo needs at least two buttons.|Eine Kombo braucht mindestens zwei Tasten.
Push the left stick all the way up|Linken Stick ganz nach oben drücken
This teaches the menu which way your controller reads up. Circle skips.|So lernt das Menü, wo oben ist. Kreis überspringt.
Stick direction saved.|Stick-Richtung gespeichert.
Controller stick|Controller-Stick
Mouse|Maus
W A S D|W A S D
Arrow keys|Pfeiltasten
Scroll wheel|Mausrad
Off|Aus
Resistance|Widerstand
Weapon|Waffe
Vibration|Vibration
Cancel|Abbrechen
Delete|Löschen
This removes its buttons, macros and combos.|Tasten, Makros und Kombos gehen verloren.
Rename|Umbenennen
Duplicate|Duplizieren
Controller|Controller
Keep at least one profile.|Mindestens ein Profil muss bleiben.
Loaded|Geladen
Cross: load this profile. Square: more options.|Kreuz: Profil laden. Viereck: weitere Optionen.
+  New profile|+  Neues Profil
Starts as a plain passthrough.|Beginnt ohne Änderungen.
Profile|Profil
Cross: change. Square: reset.|Kreuz: ändern. Viereck: zurücksetzen.
Open settings|Öffnen
Mode, dead zones, curve and more.|Modus, Totzonen, Kurve und mehr.
Acts as|Funktion
What this stick controls.|Was dieser Stick steuert.
Dead zone|Totzone
Movement ignored around the centre.|Bewegung um die Mitte, die ignoriert wird.
Anti-dead zone|Anti-Totzone
Skips the game's own dead zone.|Überspringt die Totzone des Spiels.
Max zone|Maximalzone
Stick travel that already counts as full.|Ab diesem Weg zählt Vollausschlag.
Max output|Maximale Ausgabe
Upper limit of the output.|Obergrenze der Ausgabe.
Sensitivity|Empfindlichkeit
Multiplies the output.|Multipliziert die Ausgabe.
Curve|Kurve
1 is linear. Higher gives finer aim near the centre.|1 ist linear. Höher = feineres Zielen um die Mitte.
Vertical scale|Vertikaler Faktor
Scales up and down only.|Skaliert nur oben und unten.
Rotation|Drehung
Rotates the stick, positive is clockwise.|Dreht den Stick, positiv im Uhrzeigersinn.
Direction threshold|Richtungsschwelle
When a direction counts as pressed.|Ab wann eine Richtung als gedrückt gilt.
Invert X|X umkehren
Invert Y|Y umkehren
Square stick|Quadratischer Stick
Full values in the corners.|Volle Werte in den Ecken.
Left stick|Linker Stick
Right stick|Rechter Stick
Swap sticks|Sticks tauschen
Applies when both act as controller sticks.|Gilt, wenn beide als Controller-Sticks dienen.
Mouse speed|Mausgeschwindigkeit
Pixels per second at full tilt.|Pixel pro Sekunde bei Vollausschlag.
Mouse curve|Mauskurve
Higher is more precise for small movements.|Höher ist präziser bei kleinen Bewegungen.
Scroll speed|Scrolltempo
Wheel ticks per second.|Mausrad-Schritte pro Sekunde.
Wheel step|Radschritt
Lower this if scrolling jumps too far.|Verringern, wenn das Scrollen zu weit springt.
Dead zone, curve, hair trigger and adaptive effect.|Totzone, Kurve, Hair-Trigger und adaptiver Effekt.
Hair trigger|Hair-Trigger
Any pull past the dead zone counts as full.|Jeder Zug über die Totzone zählt voll.
Press point|Auslösepunkt
When a remapped trigger counts as pressed.|Ab wann ein belegter Trigger als gedrückt gilt.
Adaptive effect|Adaptiver Effekt
DualSense only. Applied when you close the menu.|Nur DualSense. Wirkt nach Schließen des Menüs.
Effect start|Effektbeginn
Weapon uses 2 to 7.|Waffe nutzt 2 bis 7.
Weapon end|Waffenende
Effect strength|Effektstärke
Vibration frequency|Vibrationsfrequenz
Use as mouse|Als Maus nutzen
Slide a finger to move the pointer.|Mit dem Finger den Zeiger bewegen.
Pointer speed|Zeigertempo
Swipe distance|Wischweg
How far a finger travels to count as a swipe.|Weg, ab dem es als Wischen zählt.
Six zones|Sechs Zonen
Each of the six areas becomes its own button when the pad is clicked.|Jede der sechs Flächen wird beim Klicken eine eigene Taste.
Edit zones|Zonen bearbeiten
Choose what each area does.|Lege fest, was jede Fläche macht.
Touchpad zones|Touchpad-Zonen
Gyro controls|Gyro steuert
Game motion|Bewegung im Spiel
Game motion is not available with Xbox 360 output.|Mit Xbox-360-Ausgabe keine Bewegungssteuerung.
Active|Aktiv
Always|Immer
While held|Beim Halten
Press to toggle|Per Druck umschalten
Activation button|Aktivierungstaste
Mouse sensitivity|Mausempfindlichkeit
Pixels per degree.|Pixel pro Grad.
Stick range|Stickbereich
Turn speed that gives a full stick. Lower is more sensitive.|Drehtempo für Vollausschlag. Kleiner = empfindlicher.
Record a macro|Makro aufnehmen
Records controller buttons and keyboard keys with their timing, up to 20 seconds.|Nimmt Tasten mit Timing auf, bis zu 20 Sekunden.
Cross: rename. Square: delete. Assign it on the Buttons tab.|Kreuz: umbenennen. Viereck: löschen. Zuweisen unter Tasten.
New combo|Neue Kombo
Only in this profile.|Nur in diesem Profil.
New global combo|Neue globale Kombo
Works in every profile.|Gilt in jedem Profil.
If both use the same buttons|Bei gleichen Tasten
Profile combo wins|Profil-Kombo gewinnt
Global combo wins|Globale Kombo gewinnt
Custom|Eigene
Lightbar colour|Lightbar-Farbe
Each profile has its own colour.|Jedes Profil hat seine eigene Farbe.
Red|Rot
Green|Grün
Blue|Blau
Cyan|Cyan
Yellow|Gelb
Magenta|Magenta
Orange|Orange
White|Weiß
Sky|Himmelblau
Purple|Lila
Pink|Pink
Player light|Spielerlicht
Rumble|Vibration
Game vibration on or off.|Spielvibration an oder aus.
Test rumble|Vibration testen
Hold Cross|Kreuz halten
Vibrates while Cross is held.|Vibriert, solange Kreuz gehalten wird.
Turbo interval|Turbo-Intervall
One press and release cycle.|Ein Zyklus aus Drücken und Loslassen.
Sent on release|Beim Loslassen
Sent immediately|Sofort
Lightbar|Lightbar
Hold indicator|Halteanzeige
Show indicator|Anzeige zeigen
Show after|Anzeigen nach
Presses shorter than this draw nothing.|Kürzeres Drücken zeigt nichts.
Ring radius|Ringradius
Ring width|Ringbreite
Ring colour|Ringfarbe
Opacity|Deckkraft
Ring background|Ringhintergrund
Same as menu|Wie das Menü
Position X|Position X
From the screen centre.|Von der Bildschirmmitte aus.
Position Y|Position Y
Reset indicator|Anzeige zurücksetzen
Runs when the button has been held long enough.|Läuft, wenn lange genug gehalten wurde.
Hold time|Haltezeit
How long to hold.|Wie lange gehalten werden muss.
Short press|Kurzes Drücken
On release keeps the normal press away from the game while you hold.|„Beim Loslassen“ hält den normalen Druck beim Halten zurück.
Remove hold action|Halteaktion entfernen
New hold action|Neue Halteaktion
Hold a button to run a second action.|Taste halten für eine zweite Aktion.
Which button?|Welche Taste?
Cross: edit. Square: delete.|Kreuz: bearbeiten. Viereck: löschen.
Shift first|Shift zuerst
Either order|Beliebige Reihenfolge
Shift button|Shift-Taste
Hold it to use an input's shift action.|Halten, um die Shift-Aktion zu nutzen.
Shift order|Shift-Reihenfolge
Either order: Cross then the shift button also works. The normal action runs until shift is pressed.|Beliebig: auch erst Kreuz, dann Shift. Bis dahin läuft die normale Aktion.
Open menu with|Menü öffnen mit
As set in profile.lua|Wie in profile.lua
Right Fn + PS|Rechte Fn + PS
Left Fn + PS|Linke Fn + PS
PS + Options|PS + Options
Create + Options|Create + Options
Fn buttons exist only on the DualSense Edge.|Fn-Tasten hat nur der DualSense Edge.
Animations|Animationen
Sliding highlights and page transitions.|Gleitende Markierung und Seitenübergänge.
The ring shown while a button is held.|Der Ring beim Halten einer Taste.
Calibrate stick direction|Stick-Richtung kalibrieren
Done|Fertig
Not done|Offen
Run this if up and down are swapped.|Falls oben und unten vertauscht sind.
Profile popup|Profil-Einblendung
Show the profile name when you switch.|Zeigt den Profilnamen beim Wechsel.
Popup time|Einblendedauer
Window size|Fenstergröße
Share of the screen the window may fill.|Anteil des Bildschirms für das Fenster.
Background|Hintergrund
Menu colour|Menüfarbe
Follows the profile's lightbar colour. Change it under Lights & rumble.|Folgt der Lightbar-Farbe. Ändern unter Licht & Vibration.
Add shortcut|Kürzel hinzufügen
Square: remove this shortcut.|Viereck: Kürzel entfernen.
Shortcut|Kürzel
Show / hide|Ein / aus
Center|Mitte
Top left|Oben links
Top center|Oben Mitte
Top right|Oben rechts
Middle left|Mitte links
Middle right|Mitte rechts
Bottom left|Unten links
Bottom center|Unten Mitte
Bottom right|Unten rechts
Top middle|Oben Mitte
Bottom middle|Unten Mitte
Layout|Layout
Open position|Position beim Öffnen
Width|Breite
Share of the screen width.|Anteil der Bildschirmbreite.
Offset X|Versatz X
Offset Y|Versatz Y
Move with right stick|Mit rechtem Stick schieben
Accent page (US International)|Akzentseite (US International)
Needs the US International layout in Windows.|Braucht das Layout „US International“ in Windows.
Preview on screen|Vorschau auf dem Bildschirm
Hides the menu so you can see where it opens.|Blendet das Menü aus und zeigt die Position.
Keyboard preview|Tastatur-Vorschau
Reset keyboard|Tastatur zurücksetzen
Crosshair editor|Fadenkreuz-Editor
Show crosshair|Fadenkreuz anzeigen
Saved per profile.|Wird pro Profil gespeichert.
Style|Stil
Edit custom design|Eigenes Design bearbeiten
Draw your own with the editor.|Zeichne dein eigenes im Editor.
Customise this style|Diesen Stil anpassen
Opens the editor starting from the style above. Saving replaces the custom design.|Öffnet den Editor mit dem Stil oben. Speichern ersetzt das eigene Design.
Colour|Farbe
Size|Größe
Gap|Abstand
Thickness|Dicke
Outline|Umrandung
Position on screen|Position auf dem Bildschirm
Move it with the D-pad over the game.|Mit dem Steuerkreuz über dem Spiel verschieben.
Crosshair position|Fadenkreuz-Position
For this profile only.|Nur für dieses Profil.
Reset crosshair|Fadenkreuz zurücksetzen
Keeps your custom design.|Dein eigenes Design bleibt.
Cross + Dot|Kreuz + Punkt
T-shape|T-Form
Circle + Dot|Kreis + Punkt
Chevron|Winkel
Three-arm up|Dreiarm oben
Three-arm down|Dreiarm unten
Horizontal line|Waagerechte Linie
Vertical line|Senkrechte Linie
Line|Linie
Rectangle|Rechteck
Ellipse|Ellipse
Dot|Punkt
Pencil|Stift
Eraser|Radierer
Left / right|Links / rechts
Up / down|Oben / unten
Both|Beide
A design holds at most 32 shapes.|Ein Design hat höchstens 32 Formen.
Cleared. Triangle brings it back.|Geleert. Dreieck holt es zurück.
Actual size|Originalgröße
Hold Cross and move to draw.|Kreuz halten und bewegen zum Zeichnen.
Hold Cross and move to erase.|Kreuz halten und bewegen zum Löschen.
Cross at the start, Cross at the end.|Kreuz am Anfang, Kreuz am Ende.
Cross on two opposite corners.|Kreuz auf zwei Gegenecken.
Cross places a dot.|Kreuz setzt einen Punkt.
Cross picks up a shape, or everything.|Kreuz greift eine Form oder alles.
Draw / place|Zeichnen / setzen
Erase / delete|Radieren / löschen
Undo|Rückgängig
Redo|Wiederholen
Tool|Werkzeug
Mirror|Spiegeln
Clear all|Alles leeren
Save|Speichern
Save this crosshair?|Fadenkreuz speichern?
Discard|Verwerfen
Motion|Bewegung
Accents|Akzente
Space|Leertaste
Enter|Eingabe
Move panel|Fenster schieben
Symbols|Symbole
The stick is not changed.|Der Stick bleibt unverändert.
Adaptive (learned)|Adaptiv (gelernt)
Sets dead zone, drift fix, reach and filters from how you play.|Totzone, Drift, Reichweite und Filter aus deinem Spielverhalten.
Precision aiming|Präzises Zielen
Slower and steadier around the centre.|Langsamer und ruhiger um die Mitte.
Sniper|Scharfschütze
Very slow and steady for tiny corrections.|Sehr ruhig für kleinste Korrekturen.
Shooter|Shooter
Stops overshoot and keeps fast turns fast.|Stoppt Überschwingen, Drehungen bleiben schnell.
Anti-flick|Anti-Flick
Ignores the bounce to the other side when you let go.|Ignoriert das Zurückschnellen beim Loslassen.
Anti-slip|Anti-Slip
Keeps a straight direction when your thumb slips sideways.|Hält die Richtung, wenn der Daumen seitlich abrutscht.
Drift fix|Drift-Korrektur
Removes centre drift and wobble.|Entfernt Drift und Zittern.
Racing|Rennspiel
Smooth steering with a gentle centre.|Weiches Lenken mit sanfter Mitte.
Cinematic camera|Filmkamera
Very smooth camera movement.|Sehr weiche Kamerafahrten.
Fighting and platform|Kampf und Jump ’n’ Run
Snappy, with easy straight directions.|Direkt, mit leichten geraden Richtungen.
Your own values.|Deine eigenen Werte.
Preset|Voreinstellung
Learned from your own input. Read only.|Aus deinen Eingaben gelernt. Nur Anzeige.
Drift correction|Drift-Korrektur
Uses the learned centre of the stick.|Nutzt die gelernte Stick-Mitte.
Full reach|Volle Reichweite
Stretches directions that never reach the edge.|Streckt Richtungen, die den Rand nie erreichen.
Anti-flick time|Anti-Flick-Zeit
Blocks the bounce after letting go.|Blockt das Zurückschnellen nach dem Loslassen.
Anti-slip angle|Anti-Slip-Winkel
Snaps to straight up, down, left or right.|Rastet auf oben, unten, links oder rechts ein.
Precision|Präzision
Slows the stick near the centre.|Bremst den Stick nahe der Mitte.
Smoothing|Glättung
Steadies slow movement. Adds a little delay.|Beruhigt langsame Bewegung. Leichte Verzögerung.
Jitter filter|Zitterfilter
Ignores tiny shakes.|Ignoriert kleines Zittern.
Flick boost|Flick-Verstärkung
Extra output during fast flicks.|Mehr Ausgabe bei schnellen Flicks.
Data collected|Gesammelte Daten
Centre drift|Drift der Mitte
Suggested dead zone|Empfohlene Totzone
Suggested max zone|Empfohlene Maximalzone
Bounces on release|Zurückschnellen beim Loslassen
Flicks seen|Erkannte Flicks
Copy suggestions to stick settings|Empfehlungen übernehmen
Writes the dead zone and max zone to the Sticks page.|Schreibt Totzone und Maximalzone nach Sticks.
Not enough data yet. Play a while first.|Noch zu wenig Daten. Erst etwas spielen.
Suggestions copied.|Empfehlungen übernommen.
Forget what was learned|Gelerntes vergessen
Deletes the data for this stick.|Löscht die Daten dieses Sticks.
Forget learned data?|Gelernte Daten löschen?
This cannot be undone.|Das lässt sich nicht rückgängig machen.
Learn from my input|Aus meinen Eingaben lernen
All profiles. Watches the sticks while you play and saves to ds4menu-learned.lua.|Alle Profile. Beobachtet die Sticks beim Spielen, speichert in ds4menu-learned.lua.
Save your changes?|Änderungen speichern?
You changed settings in this menu.|Du hast Einstellungen geändert.
Save and close|Speichern und schließen
Discard changes|Änderungen verwerfen
Keep editing|Weiter bearbeiten
Normal click|Normaler Klick
Cross: edit. Square: clear.|Kreuz: bearbeiten. Viereck: leeren.
Cross: edit. Square: more options.|Kreuz: bearbeiten. Viereck: mehr Optionen.
How long this step lasts.|Wie lange dieser Schritt dauert.
Press|Drücken
Hold down|Halten
Release|Loslassen
Wait|Warten
Move stick|Stick bewegen
Pull trigger|Trigger ziehen
Move mouse|Maus bewegen
Scroll wheel|Mausrad
Type text|Text tippen
Wait for button|Auf Taste warten
Repeat from here|Ab hier wiederholen
End of repeat|Ende der Wiederholung
Menu action|Menü-Aktion
Press buttons or keys, then release them.|Tasten drücken und wieder loslassen.
Press and keep holding until released.|Drücken und halten bis zum Loslassen.
Release what is held.|Gehaltenes loslassen.
Do nothing for a while.|Kurz nichts tun.
Push a stick in a direction.|Stick in eine Richtung drücken.
Trigger L2 or R2 part of the way.|L2 oder R2 teilweise ziehen.
Pull L2 or R2 part of the way.|L2 oder R2 teilweise ziehen.
Move the mouse pointer.|Mauszeiger bewegen.
Turn the mouse wheel.|Mausrad drehen.
Type a line of text.|Eine Textzeile tippen.
Pause until you press or release a button.|Warten, bis du eine Taste drückst oder loslässt.
Runs the steps up to End of repeat several times.|Wiederholt die Schritte bis zum Ende mehrmals.
Closes a repeat block.|Schließt einen Wiederholblock.
Keyboard, crosshair, overlays or profile switch.|Tastatur, Fadenkreuz, Overlays oder Profilwechsel.
Edit step|Schritt bearbeiten
Step type|Schritt-Art
Buttons and keys|Tasten
What this step uses.|Was dieser Schritt nutzt.
Everything|Alles
everything|alles
Add mouse button|Maustaste hinzufügen
Clear buttons|Tasten leeren
(nothing yet)|(noch nichts)
Direction|Richtung
0 is up, 90 is right.|0 ist oben, 90 rechts.
Strength|Stärke
Trigger|Trigger
Pull|Zug
Horizontal|Horizontal
Vertical|Vertikal
Pixels, positive is right.|Pixel, positiv ist rechts.
Pixels, positive is down.|Pixel, positiv ist unten.
Ticks|Schritte
Text|Text
Typed one key at a time.|Wird Taste für Taste getippt.
Press Enter first|Zuerst Eingabe drücken
Opens the chat in many games.|Öffnet in vielen Spielen den Chat.
Press Enter after|Danach Eingabe drücken
Until it is|Bis sie
Pressed|Gedrückt
Released|Losgelassen
Give up after|Abbrechen nach
0 waits forever.|0 wartet ewig.
Times|Anzahl
The steps up to End of repeat run this often.|So oft laufen die Schritte bis zum Ende.
Add a step|Schritt hinzufügen
A macro holds at most 200 steps.|Ein Makro hat höchstens 200 Schritte.
Move up|Nach oben
Move down|Nach unten
Insert step before|Davor einfügen
Insert step after|Danach einfügen
Playback settings|Wiedergabe-Einstellungen
Loop while held needs a button or hold action.|„Beim Halten“ braucht eine Taste oder Halteaktion.
Random timing|Zufälliges Timing
Varies every duration by up to this much.|Variiert jede Dauer um bis zu diesen Wert.
Stop button|Stopp-Taste
Pressing it ends the macro at once.|Drücken beendet das Makro sofort.
+  Add step|+  Schritt hinzufügen
Buttons, waits, sticks, mouse, text, repeats and more.|Tasten, Pausen, Sticks, Maus, Text, Wiederholungen.
Record steps|Schritte aufnehmen
Adds what you play on the controller or keyboard.|Fügt an, was du spielst oder tippst.
Mode, repeats, speed, random timing and stop button.|Modus, Wiederholungen, Tempo, Zufall, Stopp-Taste.
Preview|Vorschau
Runs the timeline above without pressing anything.|Spielt die Zeitleiste ab, ohne etwas zu drücken.
Takes back the last change to the steps.|Nimmt die letzte Änderung zurück.
Nothing to undo.|Nichts rückgängig zu machen.
Empty macro|Leeres Makro
Start with no steps.|Ohne Schritte beginnen.
Press a button|Taste drücken
One short press.|Ein kurzer Druck.
Double tap|Doppeltipp
Two quick presses.|Zwei schnelle Drücke.
Long press|Langer Druck
Holds a button for a second.|Hält eine Taste eine Sekunde.
Rapid fire|Schnellfeuer
Presses R2 again and again.|Drückt R2 immer wieder.
Button combo|Tastenkombination
Two buttons together.|Zwei Tasten gleichzeitig.
Sprint|Sprint
Pushes the left stick up and clicks it.|Linken Stick nach vorn und klicken.
Chat message|Chatnachricht
Types a line in the game chat.|Tippt eine Zeile in den Spielchat.
New macro|Neues Makro
+  New macro|+  Neues Makro
Build it step by step, or start from a template.|Schritt für Schritt oder aus einer Vorlage.
Edit|Bearbeiten
Timeline|Zeitleiste
Add a step to see it here.|Füge einen Schritt hinzu.
Move step|Schritt schieben
Page|Seite
Nothing was pressed, so nothing was added.|Nichts gedrückt, nichts hinzugefügt.
Wheel page|Radialmenü-Seite
Page name|Seitenname
Shown under the wheel. L1 / R1 switch pages.|Steht unter dem Rad. L1 / R1 wechseln Seiten.
Title|Titel
Shown on the wheel instead of the action, for example "Toggle thermal scope".|Steht statt der Aktion auf dem Rad.
What happens when you let go on this slice.|Was beim Loslassen auf diesem Feld passiert.
Clear slot|Feld leeren
+  Add page|+  Seite hinzufügen
Up to five pages.|Bis zu fünf Seiten.
Delete this page|Diese Seite löschen
Pages and actions|Seiten und Aktionen
Up to five pages of eight. L1 / R1 switch them while the wheel is open.|Fünf Seiten zu acht. L1 / R1 wechseln bei offenem Rad.
DS4Lua draws at up to 30.|DS4Lua zeichnet höchstens 30.
Language, prompts, menu button and sticks.|Sprache, Symbole, Menütaste und Sticks.
Move window|Fenster schieben
Battery overlay|Akku-Anzeige
Show battery|Akku anzeigen
Draws the controller battery on screen while you play.|Zeigt den Controller-Akku beim Spielen.
When to show|Wann anzeigen
Charging or low|Beim Laden oder schwach
Only when low|Nur bei schwachem Akku
Corner|Ecke
Show percentage|Prozent anzeigen
Warn when low|Bei schwachem Akku warnen
A short popup when the controller reports a low battery.|Kurze Meldung, wenn der Controller einen schwachen Akku meldet.
Distance from the chosen corner. Move it with the D-pad.|Abstand zur Ecke. Mit dem Steuerkreuz verschieben.
Current reading|Aktueller Wert
No data|Keine Daten
DS4Lua reports no battery level for this controller.|DS4Lua meldet für diesen Controller keinen Akkustand.
Shows the controller battery on screen.|Zeigt den Controller-Akku auf dem Bildschirm.
Show / hide battery|Akku-Anzeige ein/aus
The right stick also moves the open keyboard.|Der rechte Stick verschiebt auch die offene Tastatur.
Right stick or D-pad: move   Circle: done|Rechter Stick oder Steuerkreuz: schieben   Kreis: fertig
Match button prompts|Wie die Tastensymbole
Which controller is drawn.|Welcher Controller gezeichnet wird.
Background panel|Hintergrundfläche
Show values|Werte anzeigen
Trigger pull and stick positions under the controller.|Triggerzug und Stickposition unter dem Controller.
Press anything to test it.|Drücke etwas zum Testen.
DS4LUA SETTINGS|DS4LUA EINSTELLUNGEN
Coloured face buttons|Farbige Aktionstasten
PlayStation and Xbox styles only.|Nur bei PlayStation und Xbox.
Accent colour|Akzentfarbe
Steam blue|Steam-Blau
Lightbar colour of the profile|Lightbar-Farbe des Profils
Follows the accent colour choice above.|Richtet sich nach der Akzentfarbe oben.
Copy settings from|Einstellungen kopieren von
Copy from which profile?|Von welchem Profil kopieren?
Choose what to copy|Auswählen, was kopiert wird
Emulated controller|Emulierter Controller
Copy now|Jetzt kopieren
Copy|Kopieren
Copy settings?|Einstellungen kopieren?
Select all|Alles auswählen
Select none|Nichts auswählen
Turn on at least one part first.|Schalte zuerst mindestens einen Teil ein.
Settings copied.|Einstellungen kopiert.
There is no other profile to copy from.|Es gibt kein anderes Profil zum Kopieren.
Stays pressed while held|Gedrückt, solange gehalten
Released right away|Sofort wieder loslassen
After it runs|Nach dem Auslösen
Keep it pressed until you let go, or release it at once even while you keep holding.|Gedrückt bis zum Loslassen, oder sofort lösen, auch wenn du weiter hältst.
Repeats while active. Speed is set under Lights & rumble.|Wiederholt, solange aktiv. Tempo unter Licht & Vibration.
Hold once to switch it on, hold again to switch it off.|Einmal halten schaltet ein, erneut halten schaltet aus.
Release to run|Loslassen führt aus
Release to cancel|Loslassen bricht ab
Aim with the stick|Mit dem Stick zielen
Show Edge buttons|Edge-Tasten zeigen
Fn and back buttons of the DualSense Edge.|Fn- und Rücktasten des DualSense Edge.
Cross: edit. Square: delete. Assign it on the Buttons tab.|Kreuz: bearbeiten. Viereck: löschen. Zuweisen unter Tasten.
Add controller button|Controller-Taste hinzufügen
Add keyboard key|Tastaturtaste hinzufügen
Adds to the left stick. Needs a controller with motion sensors.|Wirkt auf den linken Stick. Braucht Bewegungssensoren.
Aim & motion|Zielen & Bewegung
Radial wheel|Radialmenü
Messages|Nachrichten
Tools|Werkzeuge
Aim with|Zielen mit
Also send the button|Taste auch senden
An on-screen controller for recordings.|Ein Controller auf dem Bildschirm für Aufnahmen.
Assign it to a button, combo, hold action or the wheel.|Zuweisbar an Taste, Kombo, Halteaktion oder Radialmenü.
Backup and restore|Sichern und wiederherstellen
Button|Taste
Clear this step|Schritt leeren
Cross: choose. Square: clear.|Kreuz: wählen. Viereck: leeren.
Cross: save or restore. Stick learning data is not included.|Kreuz: sichern oder laden. Ohne Stick-Lerndaten.
Current tilt|Aktuelle Neigung
Delete step|Schritt löschen
Diagnostics|Diagnose
Down|Unten
Down left|Unten links
Down right|Unten rechts
Up|Oben
Up right|Oben rechts
Up left|Oben links
Draw time per frame|Zeichenzeit pro Bild
Draws your controller on screen while you play.|Zeigt deinen Controller beim Spielen.
Duplicate step|Schritt duplizieren
Duration|Dauer
Empty|Leer
Flick stick|Flick-Stick
Flick stick needs a game that aims with the mouse.|Flick-Stick braucht ein Spiel mit Maus-Zielen.
Flick the right stick to turn that way.|Rechten Stick schnippen, um dorthin zu drehen.
Flick threshold|Flick-Schwelle
Flick time|Flick-Dauer
Full lock angle|Winkel für Volleinschlag
Hold it, aim with a stick, let go. A short tap still sends the button.|Halten, mit Stick zielen, loslassen. Kurzes Tippen sendet die Taste.
How far the stick must be pushed.|Wie weit der Stick gedrückt sein muss.
How often your controller reports.|Wie oft der Controller meldet.
Input display|Eingabeanzeige
Input rate and draw time.|Eingaberate und Zeichenzeit.
Input updates per second|Eingaben pro Sekunde
Insert a pause after|Danach Pause einfügen
Invert steering|Lenkung umkehren
Light effect|Lichteffekt
Loop until pressed again|Schleife bis erneutes Drücken
Loop while held|Schleife beim Halten
Lowers mouse, gyro and right stick speed.|Bremst Maus, Gyro und rechten Stick.
Lua memory|Lua-Speicher
Mode|Modus
New message|Neue Nachricht
No sensor data|Keine Sensordaten
Not available|Nicht verfügbar
Only for Play.|Nur bei „Abspielen“.
Overlay frames per second|Overlay-Bilder pro Sekunde
Pause|Pause
Pixels for a full turn|Pixel für eine ganze Drehung
Play|Abspielen
Playback|Wiedergabe
Press Enter to open chat|Chat mit Eingabe öffnen
Press Enter to send|Mit Eingabe senden
Pressed|Gedrückt
Quick message|Schnellnachricht
Raise it until one flick backwards turns exactly around.|Erhöhen, bis ein Flick nach hinten genau wendet.
Recentre button|Taste zum Zentrieren
Repeat|Wiederholen
Run setup again|Einrichtung erneut starten
Save here|Hier sichern
Restore|Wiederherstellen
Script time per input|Skriptzeit pro Eingabe
Should stay well under 4 ms.|Sollte deutlich unter 4 ms bleiben.
Show / hide input display|Eingabeanzeige ein/aus
Show input display|Eingabeanzeige zeigen
Shows or hides it. Works in every profile.|Ein- und ausblenden. Gilt in jedem Profil.
Slow the left stick too|Auch linken Stick bremsen
Slower aim while you want it.|Langsameres Zielen auf Wunsch.
Slowest frame|Langsamstes Bild
Sniper button|Scharfschützen-Taste
Solid|Dauerlicht
Breathing|Atmen
Colour cycle|Farbwechsel
Heats up with R2|Glüht mit R2
Effect speed|Effekttempo
Buzz on profile switch|Vibrieren beim Profilwechsel
All profiles. A short rumble when the profile changes.|Alle Profile. Kurze Vibration beim Profilwechsel.
Runs while you play.|Läuft beim Spielen.
Speed|Tempo
Speed while active|Tempo, solange aktiv
1 is unchanged.|1 ist unverändert.
Steer by tilting|Durch Neigen lenken
Step removed|Schritt entfernt
Test: drücke irgendwas. B halten beendet.|Test: drücke irgendwas. B halten beendet.
Three slots for all your settings.|Drei Speicherplätze für alle Einstellungen.
Tilt dead zone|Neigungs-Totzone
Tilt steering|Neigungslenkung
Tilt that gives a full turn.|Neigung für Volleinschlag.
Turn the controller like a wheel.|Controller wie ein Lenkrad drehen.
What this step holds down.|Was dieser Schritt drückt.
Wheel button|Radialmenü-Taste
While held needs a button or hold action.|„Beim Halten“ braucht eine Taste oder Halteaktion.
Makes it a pause.|Macht eine Pause daraus.
Makes the current angle straight ahead.|Aktueller Winkel wird geradeaus.
The game still receives the button.|Das Spiel bekommt die Taste weiterhin.
How long the turn takes.|Wie lange die Drehung dauert.
2 plays twice as fast.|2 spielt doppelt so schnell.
Move it with the D-pad.|Mit dem Steuerkreuz verschieben.
Live value.|Live-Wert.
Long frames delay input. Turn animations off if high.|Lange Bilder verzögern Eingaben. Sonst Animationen aus.
Backup saved.|Gesichert.
Could not save the backup.|Sichern fehlgeschlagen.
That backup is damaged.|Die Sicherung ist beschädigt.
Restored. Close the menu to keep it, or discard.|Geladen. Beim Schließen speichern oder verwerfen.
A macro needs at least one step.|Ein Makro braucht mindestens einen Schritt.
Write a message under Messages first.|Schreibe zuerst unter Nachrichten eine Nachricht.
Macro editor|Makro-Editor
Macro step|Makro-Schritt
Choose your language|Sprache wählen
Choose button prompts|Tastensymbole wählen
How to open this menu|Menü öffnen mit
Teach it your sticks|Sticks kalibrieren
Next|Weiter
Finish|Fertig
D-pad: move   Square: reset   Circle: done|Steuerkreuz: schieben   Viereck: zurücksetzen   Kreis: fertig
Input → Output|Eingabe → Ausgabe
Red: dead zone   Green: max zone|Rot: Totzone   Grün: Maximalzone
Stick travel|Stickweg
White: your stick|Weiß: dein Stick
Output shape|Ausgabeform
Yellow: pushing up|Gelb: nach oben drücken
Output|Ausgabe
Pull|Zug
Menu|Menü
Keyboard preview.  Circle: back|Tastatur-Vorschau.  Kreis: zurück
D-pad: move   Square: center   Circle: done|Steuerkreuz: schieben   Viereck: zentrieren   Kreis: fertig
Stop|Stopp
Type|Tippen
Touch the pad to see which zone your finger is in.|Berühre das Pad, um deine Zone zu sehen.
Choose zone|Zone wählen
Change|Ändern
Back|Zurück
Testing: press anything. Hold Circle to stop.|Test: drücke irgendwas. Kreis halten beendet.
Hold to stop|Zum Beenden halten
Move|Bewegen
Start testing|Test starten
Close|Schließen
Choose section|Bereich wählen
Open|Öffnen
Load|Laden
Select|Auswählen
Sections|Bereiche
Options|Optionen
Delete / reset|Löschen / zurücksetzen
Close menu|Menü schließen
Choose|Wählen
Cross|Kreuz
Circle|Kreis
Square|Viereck
Triangle|Dreieck
D-pad up|Steuerkreuz oben
D-pad down|Steuerkreuz unten
D-pad left|Steuerkreuz links
D-pad right|Steuerkreuz rechts
Create / Share|Create / Share
Touchpad click|Touchpad-Klick
Mute|Stumm
Left Fn|Linke Fn
Right Fn|Rechte Fn
Left back button|Linke Rücktaste
Right back button|Rechte Rücktaste
Left stick up|Linker Stick hoch
Left stick down|Linker Stick runter
Left stick left|Linker Stick links
Left stick right|Linker Stick rechts
Right stick up|Rechter Stick hoch
Right stick down|Rechter Stick runter
Right stick left|Rechter Stick links
Right stick right|Rechter Stick rechts
Touchpad left click|Touchpad-Klick links
Touchpad right click|Touchpad-Klick rechts
Swipe up|Nach oben wischen
Swipe down|Nach unten wischen
Swipe left|Nach links wischen
Swipe right|Nach rechts wischen
Touchpad top left|Touchpad oben links
Touchpad top middle|Touchpad oben Mitte
Touchpad top right|Touchpad oben rechts
Touchpad bottom left|Touchpad unten links
Touchpad bottom middle|Touchpad unten Mitte
Touchpad bottom right|Touchpad unten rechts
Backspace|Rücktaste
Left Shift|Umschalt links
Right Shift|Umschalt rechts
Left Ctrl|Strg links
Right Ctrl|Strg rechts
Left Alt|Alt links
Right Alt|Alt Gr
Caps Lock|Feststelltaste
Arrow Up|Pfeil hoch
Arrow Down|Pfeil runter
Arrow Left|Pfeil links
Arrow Right|Pfeil rechts
Insert|Einfg
Home|Pos1
End|Ende
Page Up|Bild auf
Page Down|Bild ab
Print Screen|Druck
Volume mute|Ton aus
Volume down|Leiser
Volume up|Lauter
Next track|Nächster Titel
Previous track|Voriger Titel
Play / Pause|Wiedergabe / Pause
Windows|Windows
]==]

local de = {}
for line in raw:gmatch("[^\r\n]+") do
  local en, text = line:match("^(.-)|(.*)$")
  if en then de[en] = text end
end

L.de = de
local cache, count = {}, 0
local lookup

-- strings that are built from parts; %1 parts are translated again
local patterns = {
  {"^Pad: (.*)$", "Pad: %s"},
  {"^Mouse (%a+%d?)$", "Maus %s"},
  {"^Profile: (.*) %(while held%)$", "Profil: %s (beim Halten)"},
  {"^Profile: (.*)$", "Profil: %s"},
  {"^(.*), turbo$", "%s, Turbo"},
  {"^(.*), once$", "%s, einmal"},
  {"^(.*), toggle$", "%s, umschaltend"},
  {"^(.-)  /  shift: (.*)$", "%s  /  Shift: %s"},
  {"^Shift: (.*)$", "Shift: %s"},
  {"^(.*) %(while shift is held%)$", "%s (mit Shift)"},
  {"^(.*) hold$", "%s halten"},
  {"^Only works while (.*) is loaded%.$", "Gilt nur, wenn %s geladen ist."},
  {"^(.*) loaded%.$", "%s geladen."},
  {"^Delete page (%d+)%?$", "Seite %s löschen?"},
  {"^Delete (.*)%?$", "%s löschen?"},
  {"^(.*) Square: delete%.$", "%s Viereck: löschen."},
  {"^Hold two or more buttons%. (.*)$", "Zwei oder mehr Tasten halten. %s"},
  {"^(%d+%.%d s) (.*)$", "%s %s"},
  {"^<   (.*)   >$", "<   %s   >"},
  {"^‹(%s+)(.-)(%s+)›$", "‹%s%s%s›"},
  {"^Mirror: (.*)$", "Spiegeln: %s"},
  {"^Cursor: (.*)$", "Cursor: %s"},
  {"^Shapes: (.*)$", "Formen: %s"},
  {"^(%d+%.%d s), (%d+) changes$", "%s, %s Änderungen"},
  {"^Macro (%d+)$", "Makro %s"},
  {"^Say: (.*)$", "Sagen: %s"},
  {"^Page (%d+) of (%d+)$", "Seite %s von %s"},
  {"^Page (%d+)$", "Seite %s"},
  {"^(%d+) steps  %-  (.*)$", "%s Schritte  -  %s"},
  {"^Wait until (.*) is released$", "Warten bis %s losgelassen"},
  {"^Wait until (.*) is pressed$", "Warten bis %s gedrückt"},
  {"^(.-)  (%d+°)  (%d+%%)$", "%s  %s  %s"},
  {"^Controller battery low %((%d+)%%%)$", "Controller-Akku schwach (%s%%)"},
  {"^(%d+) selected$", "%s gewählt"},
  {"^From (.-) into (.-)%.$", "Von %s nach %s."},
  {"^The chosen parts of (.*) are replaced%.$", "Die gewählten Teile von %s werden ersetzt."},
  {"^Slot (%d+)$", "Speicherplatz %s"},
  {"^(%d+) profiles$", "%s Profile"},
  {"^Step (%d+) of 4%. Circle goes back%.$", "Schritt %s von 4. Kreis geht zurück."},
  {"^Step (%d+)$", "Schritt %s"},
  {"^(.-)  (%d+%.%d%d s)$", "%s  %s"},
  {"^Key (%d+)$", "Taste %s"},
}

function lookup(s)
  if de[s] then return de[s] end
  for _, p in ipairs(patterns) do
    local a, b, c = s:match(p[1])
    if a then
      return string.format(p[2], lookup(a), b and lookup(b), c and lookup(c))
    end
  end
  if s:find(" + ", 1, true) then
    local parts, start = {}, 1
    while true do
      local i = s:find(" + ", start, true)
      parts[#parts+1] = lookup(s:sub(start, i and i - 1))
      if not i then break end
      start = i + 3
    end
    return table.concat(parts, " + ")
  end
  return s
end

-- button names follow the prompt style; PlayStation styles keep the written names
local buttonWords, restyled = {}, false
function L.set(language, style, label)
  style = style or "ps5"
  if language == L.current and style == L.style then return end
  L.current, L.style, cache, count = language, style, {}, 0
  restyled = not (style == "ps5" or style == "ps4" or style == "classic")
  if restyled and label then
    local c, o, q, t = label("cross"), label("circle"), label("square"), label("triangle")
    buttonWords = {Cross=c, Circle=o, Square=q, Triangle=t, Kreuz=c, Kreis=o, Viereck=q, Dreieck=t,
      L1=label("l1"), R1=label("r1"), L2=label("l2"), R2=label("r2"), L3=label("l3")}
  end
end

-- only in sentences, so crosshair shapes called Cross, Circle or Square keep their names
local function restyle(s)
  if not restyled or not (s:find("[%.:]") or s:find("^Hold ") or s:find(" halten$")) then return s end
  -- "Cross + Dot" is a shape, and file names keep their text
  return (s:gsub("%f[%w](%w+)%f[%W]", buttonWords))
end

function L.tr(s)
  if type(s) ~= "string" or s == "" or (L.current ~= "de" and not restyled) then return s end
  local out = cache[s]
  if not out then
    out = restyle(L.current == "de" and lookup(s) or s)
    if count > 3000 then cache, count = {}, 0 end
    cache[s], count = out, count + 1
  end
  return out
end

L.words = {
  "aber", "alle", "also", "auch", "bin", "bis", "bitte", "danke", "dann", "das", "dass", "dein", "denn", "der",
  "die", "doch", "ein", "eine", "einen", "gerade", "gern", "gleich", "gut", "habe", "haben", "hallo", "heute",
  "hier", "ich", "immer", "ist", "jetzt", "kann", "kein", "komm", "kurz", "machen", "mal", "mein", "mich",
  "mir", "mit", "morgen", "nach", "nein", "nicht", "noch", "nur", "oder", "okay", "schon", "sehr", "sind",
  "spiel", "spielen", "super", "und", "uns", "von", "was", "weil", "wenn", "wie", "wieder", "will", "wir",
  "wollen", "zusammen",
}
return L

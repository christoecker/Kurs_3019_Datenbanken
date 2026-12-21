# Line Protocol: eine Zeile je Punkt
# messung,tag1=...,tag2=... feld1=...,feld2=... zeitstempel (ns seit 1970)

# Kennwerte eines Heizvorgangs (ein Punkt, drei Felder)
heizvorgang,anlage=Testzelle,quelle=sps heizdauer_s=4.12,starttemperatur=24.8,gewicht_g=118.4 1797236400000000000

# Zwei Punkte der Temperaturkurve (je ein Feld, 100 ms Abstand)
heizung,anlage=Testzelle,quelle=sps temperatur=24.8 1797236400000000000
heizung,anlage=Testzelle,quelle=sps temperatur=25.1 1797236400100000000

# Der Alarm, den die Datenbank selbst schreibt
alarm,anlage=Testzelle mittel_s=6.31 1797236404120000000

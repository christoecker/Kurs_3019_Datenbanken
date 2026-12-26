# Termin 8, Demo "Tippfehler im Feldnamen": Zeile in InfluxDB einfügen
# Load Data > Buckets > demonstrator > Add Data > Line Protocol > Enter Manually
# Genau die eine Zeile unten einfügen (ohne Zeitstempel = jetzt), Precision egal.
# "heizdaur_s" statt "heizdauer_s" ist Absicht.
# Aufräumen: Vorgeschichte-Skript mit -Leeren neu einspielen
# (oder influx delete mit dem Prädikat quelle="handeingabe").
heizvorgang,anlage=Testzelle,quelle=handeingabe heizdaur_s=4.2,starttemperatur=24.8

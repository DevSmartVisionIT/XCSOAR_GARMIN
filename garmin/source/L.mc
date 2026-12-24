import Toybox.Application;
import Toybox.Lang;
import Toybox.System;

// Screen texts. Portuguese is the key; the table holds EN, DE, FR, ES.
module L {
    var choice = -1;  // -1 follows the watch; 0 PT, 1 EN, 2 DE, 3 FR, 4 ES.
    var lang = 0;
    var table = null;

    function load() as Void {
        var saved = Application.Storage.getValue("lang");
        choice = saved instanceof Lang.Number ? saved : -1;
        apply();
    }

    function next() as Void {
        choice = choice == 4 ? -1 : choice + 1;
        Application.Storage.setValue("lang", choice);
        apply();
    }

    function watchLanguage() as Number {
        var code = System.getDeviceSettings().systemLanguage;
        if (code == System.LANGUAGE_POR) { return 0; }
        if (code == System.LANGUAGE_DEU) { return 2; }
        if (code == System.LANGUAGE_FRE) { return 3; }
        if (code == System.LANGUAGE_SPA) { return 4; }
        return 1;
    }

    function apply() as Void {
        lang = choice < 0 ? watchLanguage() : choice;
        table = lang == 0 ? null : build();
    }

    function name() as String {
        if (choice < 0) { return "Auto"; }
        return ["Portugues", "English", "Deutsch", "Francais", "Espanol"][choice] as String;
    }

    function t(text) {
        if (table == null) { return text; }
        var row = (table as Dictionary)[text];
        return row == null ? text : (row as Array)[lang - 1];
    }

    function build() as Dictionary {
        return {
            "MENU" => ["MENU", "MENUE", "MENU", "MENU"],
            "VOOS" => ["FLIGHTS", "FLUEGE", "VOLS", "VUELOS"],
            "PILOTO" => ["PILOT", "PILOT", "PILOTE", "PILOTO"],
            "AGUARDANDO ANDROID" => ["WAITING ANDROID", "WARTE AUF ANDROID", "ATTENTE ANDROID", "ESPERANDO ANDROID"],
            "AJUSTES" => ["SETTINGS", "EINSTELLUNGEN", "REGLAGES", "AJUSTES"],
            "ALT GARMIN: " => ["GARMIN ALT: ", "GARMIN HOEHE: ", "ALT GARMIN: ", "ALT GARMIN: "],
            "ALTURA" => ["HEIGHT", "HOEHE", "HAUTEUR", "ALTURA"],
            "AREA" => ["AREA", "SEKTOR", "ZONE", "AREA"],
            "REGISTRADO (DEMO)" => ["LOGGED (DEMO)", "NOTIERT (DEMO)", "NOTE (DEMO)", "REGISTRADO (DEMO)"],
            "REGISTRADO" => ["LOGGED", "NOTIERT", "NOTE", "REGISTRADO"],
            "REGISTRAR" => ["LOG", "NOTIEREN", "NOTER", "REGISTRAR"],
            "REGISTRO ENVIADO" => ["LOG SENT", "EINTRAG GESENDET", "NOTE ENVOYEE", "REGISTRO ENVIADO"],
            "CANCELAMENTO ENVIADO" => ["CANCEL SENT", "STORNO GESENDET", "ANNUL. ENVOYEE", "ANULACION ENVIADA"],
            "AUTO GIRO: NAO" => ["AUTO CIRCLE: NO", "AUTO KREIS: NEIN", "AUTO SPIRALE: NON", "AUTO GIRO: NO"],
            "AUTO GIRO: SIM" => ["AUTO CIRCLE: YES", "AUTO KREIS: JA", "AUTO SPIRALE: OUI", "AUTO GIRO: SI"],
            "AVISO DE " => ["NOTICE OF ", "ANSAGE ", "PREAVIS ", "AVISO DE "],
            "Abre " => ["Opens ", "Offen ", "Ouvre ", "Abre "],
            "Agudo" => ["High", "Hoch", "Aigu", "Agudo"],
            "Ajustar largada" => ["Start gate setup", "Startlinie", "Regler depart", "Ajustar salida"],
            "Ajustes" => ["Settings", "Einstellungen", "Reglages", "Ajustes"],
            "Aviso de " => ["Notice ", "Ansage ", "Preavis ", "Aviso de "],
            "CASA" => ["HOME", "HEIM", "BASE", "CASA"],
            "CASA: REMARCAR" => ["HOME: REMARK", "HEIM: NEU", "BASE: REFAIRE", "CASA: REMARCAR"],
            "CHEG. CASA" => ["ARR. HOME", "ANK. HEIM", "ARR. BASE", "LLEG. CASA"],
            "CHEG. PT" => ["ARR. PT", "ANK. PKT", "ARR. PT", "LLEG. PT"],
            "COMANDO ENVIADO" => ["COMMAND SENT", "BEFEHL GESENDET", "ORDRE ENVOYE", "ORDEN ENVIADA"],
            "COMPETICAO" => ["COMPETITION", "WETTBEWERB", "COMPETITION", "COMPETICION"],
            "COMPROVACOES" => ["PROOFS", "NACHWEISE", "PREUVES", "PRUEBAS"],
            "CONECTIVIDADE" => ["CONNECTIVITY", "VERBINDUNG", "CONNEXION", "CONEXION"],
            "CONFIRMA? START" => ["CONFIRM? START", "BESTAETIGEN? START", "CONFIRMER? START", "CONFIRMA? START"],
            "CONFIRMA?" => ["CONFIRM?", "SICHER?", "CONFIRMER?", "CONFIRMA?"],
            "CONFORME XCSOAR" => ["FROM XCSOAR", "LAUT XCSOAR", "SELON XCSOAR", "SEGUN XCSOAR"],
            "Cancelado" => ["Cancelled", "Abgebrochen", "Annule", "Cancelado"],
            "Cancelar aviso" => ["Cancel notice", "Ansage loeschen", "Annuler preavis", "Cancelar aviso"],
            "DELTA AAT" => ["AAT DELTA", "AAT DELTA", "DELTA AAT", "DELTA AAT"],
            "DEMO SIMULADO" => ["SIMULATED DEMO", "DEMO SIMULIERT", "DEMO SIMULEE", "DEMO SIMULADA"],
            "DEMO: NAO" => ["DEMO: NO", "DEMO: NEIN", "DEMO: NON", "DEMO: NO"],
            "DEMO: SIM" => ["DEMO: YES", "DEMO: JA", "DEMO: OUI", "DEMO: SI"],
            "CANCELADO (DEMO)" => ["CANCELLED (DEMO)", "STORNIERT (DEMO)", "ANNULE (DEMO)", "CANCELADO (DEMO)"],
            "SEM REGISTRO" => ["NOT LOGGED", "OHNE EINTRAG", "NON NOTE", "SIN REGISTRO"],
            "DIAGNOSTICO" => ["DIAGNOSTICS", "DIAGNOSE", "DIAGNOSTIC", "DIAGNOSTICO"],
            "DIR " => ["R ", "RE ", "DR ", "DER "],
            "DIR" => ["R", "RE", "DR", "DER"],
            "Dir " => ["R ", "Re ", "Dr ", "Der "],
            "  Esq " => ["  L ", "  Li ", "  Ga ", "  Izq "],
            "ENVIANDO" => ["SENDING", "SENDE", "ENVOI", "ENVIANDO"],
            "ESQ " => ["L ", "LI ", "GA ", "IZQ "],
            "ESQ" => ["L", "LI", "GA", "IZQ"],
            "ESTADO --" => ["STATE --", "STATUS --", "ETAT --", "ESTADO --"],
            "ESTATISTICAS" => ["STATISTICS", "STATISTIK", "STATISTIQUES", "ESTADISTICAS"],
            "Encerra a gravacao" => ["Stops recording", "Stoppt Aufnahme", "Arrete l'enreg.", "Detiene grabacion"],
            "FAIXA " => ["GATE ", "LINIE ", "PORTE ", "PUERTA "],
            "FAIXA ABERTA" => ["GATE OPEN", "LINIE OFFEN", "PORTE OUVERTE", "PUERTA ABIERTA"],
            "FAIXA ABRE " => ["GATE OPENS ", "LINIE OFFEN ", "OUVERTURE ", "SE ABRE "],
            "FAIXA EM 1 MIN" => ["GATE IN 1 MIN", "LINIE IN 1 MIN", "PORTE DANS 1 MIN", "PUERTA EN 1 MIN"],
            "FAIXA EM 5 MIN" => ["GATE IN 5 MIN", "LINIE IN 5 MIN", "PORTE DANS 5 MIN", "PUERTA EN 5 MIN"],
            "FALHOU" => ["FAILED", "FEHLER", "ECHEC", "FALLO"],
            "FECHADO" => ["CLOSED", "ZU", "FERME", "CERRADO"],
            "ABERTO" => ["OPEN", "OFFEN", "OUVERT", "ABIERTO"],
            "ABERTA " => ["OPEN ", "OFFEN ", "OUVERTE ", "ABIERTA "],
            "GIRANDO " => ["CIRCLING ", "KREISEN ", "SPIRALE ", "GIRANDO "],
            "GIRANDO --" => ["CIRCLING --", "KREISEN --", "SPIRALE --", "GIRANDO --"],
            "GPS ALT: " => ["GPS ALT: ", "GPS HOEHE: ", "ALT GPS: ", "ALT GPS: "],
            "GPS EVENTOS: " => ["GPS EVENTS: ", "GPS EREIGN.: ", "EVENEM. GPS: ", "EVENTOS GPS: "],
            "GPS QUALIDADE: " => ["GPS QUALITY: ", "GPS GUETE: ", "QUALITE GPS: ", "CALIDAD GPS: "],
            "GRAVANDO VOO" => ["RECORDING", "AUFNAHME", "ENREGISTREMENT", "GRABANDO VUELO"],
            "Grave" => ["Low", "Tief", "Grave", "Grave"],
            "HIBRIDO" => ["HYBRID", "HYBRID", "HYBRIDE", "HIBRIDO"],
            "IDADE: " => ["AGE: ", "ALTER: ", "AGE: ", "EDAD: "],
            "IGC: DESCONHECIDO" => ["IGC: UNKNOWN", "IGC: UNBEKANNT", "IGC: INCONNU", "IGC: DESCONOCIDO"],
            "INSTRUCAO" => ["TRAINING", "SCHULUNG", "INSTRUCTION", "INSTRUCCION"],
            "INTEG. 30 s" => ["AVG 30 s", "MITTEL 30 s", "MOY. 30 s", "MEDIA 30 s"],
            "IR " => ["GO ", "ZU ", "VERS ", "IR "],
            "LARGADA --:--" => ["START --:--", "ABFLUG --:--", "DEPART --:--", "SALIDA --:--"],
            "LARGADA" => ["START", "ABFLUG", "DEPART", "SALIDA"],
            "0 LARGADA" => ["0 START", "0 ABFLUG", "0 DEPART", "0 SALIDA"],
            "LARGOU " => ["STARTED ", "ABFLUG ", "PARTI ", "SALIO "],
            "LASTRO 30 s" => ["BALLAST 30 s", "BALLAST 30 s", "BALLAST 30 s", "LASTRE 30 s"],
            "LASTRO VAZIO" => ["BALLAST EMPTY", "BALLAST LEER", "BALLAST VIDE", "LASTRE VACIO"],
            "LASTRO" => ["BALLAST", "BALLAST", "BALLAST", "LASTRE"],
            "MARCAR CASA" => ["MARK HOME", "HEIM SETZEN", "MARQUER BASE", "MARCAR CASA"],
            "MEDIA" => ["AVERAGE", "MITTEL", "MOYENNE", "MEDIA"],
            "MODO: " => ["MODE: ", "MODUS: ", "MODE: ", "MODO: "],
            "Marcado aqui" => ["Marked here", "Hier gesetzt", "Marque ici", "Marcado aqui"],
            "Marcar ponto 0" => ["Mark point 0", "Punkt 0 setzen", "Marquer point 0", "Marcar punto 0"],
            "Medio" => ["Middle", "Mittel", "Moyen", "Medio"],
            "NAVEGACAO" => ["NAVIGATION", "NAVIGATION", "NAVIGATION", "NAVEGACION"],
            "Na decolagem" => ["At takeoff", "Beim Start", "Au decollage", "En despegue"],
            "Nome do ponto 01" => ["Point 01 name", "Name Punkt 01", "Nom point 01", "Nombre punto 01"],
            "PACOTES RX: " => ["RX PACKETS: ", "PAKETE RX: ", "PAQUETS RX: ", "PAQUETES RX: "],
            "PARA AJUSTAR" => ["TO ADJUST", "ZUM AENDERN", "POUR REGLER", "PARA AJUSTAR"],
            "PERNAS km | vel" => ["LEGS km | speed", "SCHENKEL km | V", "BRANCHES km | V", "TRAMOS km | vel"],
            "PERNAS mi | vel" => ["LEGS mi | speed", "SCHENKEL mi | V", "BRANCHES mi | V", "TRAMOS mi | vel"],
            "PLAN N " => ["GR REQ ", "GZ NOET ", "FIN. REQ ", "PLAN N "],
            "PLAN A" => ["GR NOW", "GZ IST", "FINESSE", "PLAN A"],
            "PONTO ATUAL" => ["CURRENT POINT", "AKT. PUNKT", "POINT ACTUEL", "PUNTO ACTUAL"],
            "PONTO DE VIRADA" => ["TURNPOINT", "WENDEPUNKT", "POINT VIRAGE", "PUNTO DE GIRO"],
            "PONTO" => ["POINT", "PUNKT", "POINT", "PUNTO"],
            "PONTUACAO" => ["SCORE", "WERTUNG", "SCORE", "PUNTUACION"],
            "PRESSAO: " => ["PRESSURE: ", "DRUCK: ", "PRESSION: ", "PRESION: "],
            "PROVA" => ["TASK", "AUFGABE", "EPREUVE", "PRUEBA"],
            "Proa +1" => ["Course +1", "Kurs +1", "Cap +1", "Rumbo +1"],
            "Proa +10" => ["Course +10", "Kurs +10", "Cap +10", "Rumbo +10"],
            "Proa -1" => ["Course -1", "Kurs -1", "Cap -1", "Rumbo -1"],
            "Proa -10" => ["Course -10", "Kurs -10", "Cap -10", "Rumbo -10"],
            "REGISTRO NO XCSOAR" => ["LOG IN XCSOAR", "LOG IN XCSOAR", "LOG DANS XCSOAR", "REGISTRO EN XCSOAR"],
            "REJEITADOS: " => ["REJECTED: ", "VERWORFEN: ", "REJETES: ", "RECHAZADOS: "],
            "RESTA" => ["LEFT", "REST", "RESTE", "QUEDA"],
            "RX RECENTE" => ["RX RECENT", "RX AKTUELL", "RX RECENT", "RX RECIENTE"],
            "SAIDA " => ["EXIT ", "AUSFLUG ", "SORTIE ", "SALIDA "],
            "SEGURE UP" => ["HOLD UP", "UP HALTEN", "MAINTENIR UP", "MANTENGA UP"],
            "SEM CASA" => ["NO HOME", "KEIN HEIM", "PAS DE BASE", "SIN CASA"],
            "SEM CONFIRMACAO" => ["NOT CONFIRMED", "UNBESTAETIGT", "NON CONFIRME", "SIN CONFIRMAR"],
            "SEM DADOS XCSOAR" => ["NO XCSOAR DATA", "KEINE XCSOAR-DATEN", "SANS DONNEES XCSOAR", "SIN DATOS XCSOAR"],
            "SEM EVENTOS" => ["NO EVENTS", "KEINE EREIGNISSE", "AUCUN EVENEMENT", "SIN EVENTOS"],
            "SEM GPS" => ["NO GPS", "KEIN GPS", "PAS DE GPS", "SIN GPS"],
            "SEM LINK" => ["NO LINK", "KEIN LINK", "PAS DE LIEN", "SIN ENLACE"],
            "SEM SOM" => ["NO SOUND", "KEIN TON", "PAS DE SON", "SIN SONIDO"],
            "SOM VARIO: NAO" => ["VARIO SOUND: NO", "VARIOTON: NEIN", "SON VARIO: NON", "SONIDO VARIO: NO"],
            "SOM VARIO: SIM" => ["VARIO SOUND: YES", "VARIOTON: JA", "SON VARIO: OUI", "SONIDO VARIO: SI"],
            "SONS DESLIGADOS" => ["SOUNDS OFF", "TOENE AUS", "SONS COUPES", "SONIDOS APAGADOS"],
            "START ABRE" => ["START OPENS", "START OEFFNET", "START OUVRE", "START ABRE"],
            "START REGISTRA" => ["START LOGS", "START: NOTIEREN", "START NOTE", "START REGISTRA"],
            "START CONFIRMA" => ["START CONFIRMS", "START BESTAETIGT", "START CONFIRME", "START CONFIRMA"],
            "START CANCELA" => ["START CANCELS", "START: STORNO", "START ANNULE", "START CANCELA"],
            "START FECHA" => ["START CLOSES", "START SCHLIESST", "START FERME", "START CIERRA"],
            "START MENU" => ["START MENU", "START MENUE", "START MENU", "START MENU"],
            "START: AJUSTAR" => ["START: SET", "START: EINSTELLEN", "START: REGLER", "START: AJUSTAR"],
            "START: LARGUEI" => ["START: CROSSED", "START: ABGEFLOGEN", "START: PARTI", "START: SALI"],
            "START: RECEBI" => ["START: GOT IT", "START: ERHALTEN", "START: RECU", "START: RECIBIDO"],
            "START: RELARGAR" => ["START: RESTART", "START: NEUSTART", "START: REPARTIR", "START: RESALIR"],
            "SUBIDA ft/min" => ["CLIMB ft/min", "STEIGEN ft/min", "MONTEE ft/min", "SUBIDA ft/min"],
            "SUBIDA m/s" => ["CLIMB m/s", "STEIGEN m/s", "MONTEE m/s", "SUBIDA m/s"],
            "Sair do app" => ["Exit app", "App beenden", "Quitter", "Salir"],
            "Sem GPS" => ["No GPS", "Kein GPS", "Pas de GPS", "Sin GPS"],
            "TEMPO x ft/min" => ["TIME x ft/min", "ZEIT x ft/min", "TEMPS x ft/min", "TIEMPO x ft/min"],
            "TEMPO x m/s" => ["TIME x m/s", "ZEIT x m/s", "TEMPS x m/s", "TIEMPO x m/s"],
            "TEMPOS" => ["TIMES", "ZEITEN", "TEMPS", "TIEMPOS"],
            "TERMICAS" => ["THERMALS", "THERMIK", "THERMIQUES", "TERMICAS"],
            "TESTANDO SOM" => ["SOUND TEST", "TONTEST", "TEST DU SON", "PROBANDO SONIDO"],
            "Tempo de lastro" => ["Ballast time", "Ballastzeit", "Temps ballast", "Tiempo de lastre"],
            "Tela em voo" => ["Screen in flight", "Anzeige im Flug", "Ecran en vol", "Pantalla en vuelo"],
            "Do relogio" => ["Watch setting", "Wie Uhr", "Selon montre", "Segun reloj"],
            "TELA " => ["SCREEN ", "ANZEIGE ", "ECRAN ", "PANTALLA "],
            "Planador" => ["Glider", "Flugzeug", "Planeur", "Planeador"],
            "Pista" => ["Field", "Platz", "Terrain", "Pista"],
            "Da decolagem" => ["Take-off", "Startplatz", "Decollage", "Despegue"],
            "SEM LISTA" => ["NO LIST", "KEINE LISTE", "PAS DE LISTE", "SIN LISTA"],
            "ENVIADO" => ["SENT", "GESENDET", "ENVOYE", "ENVIADO"],
            "FALHA NO ENVIO" => ["SEND FAILED", "SENDEFEHLER", "ECHEC D'ENVOI", "ERROR DE ENVIO"],
            "Prova" => ["Task", "Aufgabe", "Epreuve", "Prueba"],
            "Ativa no XCSoar" => ["Active in XCSoar", "Aktiv in XCSoar", "Active XCSoar", "Activa en XCSoar"],
            "PROVA CARREGADA" => ["TASK LOADED", "AUFGABE GELADEN", "EPREUVE CHARGEE", "PRUEBA CARGADA"],
            "Sobre" => ["About", "Info", "A propos", "Acerca de"],
            "Projeto aberto" => ["Open project", "Offenes Projekt", "Projet ouvert", "Proyecto abierto"],
            "Aceitamos doações" => ["Donations welcome", "Spenden willkommen", "Dons acceptes", "Aceptamos donativos"],
            "Testar som" => ["Test sound", "Ton testen", "Tester le son", "Probar sonido"],
            "Tom do som" => ["Sound pitch", "Tonhoehe", "Tonalite", "Tono del sonido"],
            "UNID.: IMPERIAL" => ["UNITS: IMPERIAL", "EINH.: IMPERIAL", "UNITES: IMPERIAL", "UNID.: IMPERIAL"],
            "UNID.: METRICO" => ["UNITS: METRIC", "EINH.: METRISCH", "UNITES: METRIQUE", "UNID.: METRICO"],
            "UP/DOWN TELAS" => ["UP/DOWN PAGES", "UP/DOWN SEITEN", "UP/DOWN PAGES", "UP/DOWN PANTALLAS"],
            "V. IDEAL" => ["SPEED TO FLY", "SOLLFAHRT", "V. OPTIMALE", "V. OPTIMA"],
            "VAZIO" => ["EMPTY", "LEER", "VIDE", "VACIO"],
            "VEL. SOLO" => ["GND SPEED", "V. GRUND", "V. SOL", "VEL. SUELO"],
            "VENTO x ALTURA" => ["WIND x HEIGHT", "WIND x HOEHE", "VENT x HAUTEUR", "VIENTO x ALTURA"],
            "VER " => ["SEE ", "INFO ", "VOIR ", "VER "],
            "VOLTAR" => ["BACK", "ZURUECK", "RETOUR", "VOLVER"],
            "VOO GRAVADO" => ["FLIGHT SAVED", "FLUG GESPEICHERT", "VOL ENREGISTRE", "VUELO GUARDADO"],
            "VOO LOCAL" => ["LOCAL FLIGHT", "PLATZFLUG", "VOL LOCAL", "VUELO LOCAL"],
            "VOO" => ["FLIGHT", "FLUG", "VOL", "VUELO"],
            "Tipo do voo" => ["Flight type", "Flugart", "Type de vol", "Tipo de vuelo"],
            "Competicao" => ["Competition", "Wettbewerb", "Competition", "Competicion"],
            "Nova competicao" => ["New competition", "Neuer Wettbewerb", "Nouvelle compet.", "Nueva competicion"],
            "Encerrar voo" => ["End flight", "Flug beenden", "Terminer le vol", "Terminar vuelo"],
            "Iniciar voo" => ["Start flight", "Flug starten", "Demarrer le vol", "Iniciar vuelo"],
            "Gravando" => ["Recording", "Aufnahme", "Enregistre", "Grabando"],
            "Automatico pelo GPS" => ["Automatic by GPS", "Automatisch per GPS", "Auto par GPS", "Automatico por GPS"],
            "Voos" => ["Flights", "Fluege", "Vols", "Vuelos"],
            "Piloto" => ["Pilot", "Pilot", "Pilote", "Piloto"],
            "Estatisticas" => ["Statistics", "Statistik", "Statistiques", "Estadisticas"],
            "Nenhuma" => ["None", "Keiner", "Aucune", "Ninguna"],
            "Sem voos" => ["No flights", "Keine Fluege", "Aucun vol", "Sin vuelos"],
            "Tipo" => ["Type", "Art", "Type", "Tipo"],
            "Duracao" => ["Duration", "Dauer", "Duree", "Duracion"],
            "Distancia" => ["Distance", "Strecke", "Distance", "Distancia"],
            "Pontos" => ["Points", "Punkte", "Points", "Puntos"],
            "Termicas" => ["Thermals", "Thermik", "Thermiques", "Termicas"],
            "Melhor termica" => ["Best thermal", "Beste Thermik", "Meilleure therm.", "Mejor termica"],
            "Apagar voo" => ["Delete flight", "Flug loeschen", "Effacer le vol", "Borrar vuelo"],
            "Horas" => ["Hours", "Stunden", "Heures", "Horas"],
            "Provas" => ["Tasks", "Aufgaben", "Epreuves", "Pruebas"],
            "Competicoes" => ["Competitions", "Wettbewerbe", "Competitions", "Competiciones"],
            "Voo local" => ["Local flights", "Platzfluege", "Vols locaux", "Vuelos locales"],
            "Instrucao" => ["Training", "Schulung", "Instruction", "Instruccion"],
            "Navegacao" => ["Navigation", "Navigation", "Navigation", "Navegacion"],
            "Voo salvo" => ["Flight saved", "Gespeichert", "Vol enregistre", "Vuelo guardado"],
            "Toque de novo" => ["Tap again", "Nochmals tippen", "Toucher encore", "Toque otra vez"],
            "Tempo total" => ["Total time", "Gesamtzeit", "Temps total", "Tiempo total"],
            "Encher" => ["Fill", "Fuellen", "Remplir", "Llenar"],
            "Lastro completo" => ["Full ballast", "Voller Ballast", "Ballast plein", "Lastre completo"],
            "Cheio" => ["Full", "Voll", "Plein", "Lleno"],
            " BATIDO" => [" REACHED", " ERREICHT", " ATTEINT", " ALCANZADO"],
            "TOTAL " => ["TOTAL ", "GESAMT ", "TOTAL ", "TOTAL "],
            " graus" => [" deg", " Grad", " deg", " grados"]
        };
    }
}

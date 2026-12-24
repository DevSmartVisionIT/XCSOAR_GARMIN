package app.xcnopulso.bridge;

import java.util.HashMap;
import java.util.Locale;
import java.util.Map;

/** Screen texts, in the phone's language. Portuguese is the key, as on the watch. */
public final class L {
    private static final String[] LANGUAGES = {"en", "de", "fr", "es"};
    private static final Map<String, String[]> TABLE = new HashMap<>();

    static {
        add("Ligar a ponte",
            "Start the bridge",
            "Brücke starten",
            "Démarrer la passerelle",
            "Iniciar el puente");
        add("Testar no relógio (30 s)",
            "Test on the watch (30 s)",
            "Auf der Uhr testen (30 s)",
            "Tester sur la montre (30 s)",
            "Probar en el reloj (30 s)");
        add("Desligar a ponte",
            "Stop the bridge",
            "Brücke stoppen",
            "Arrêter la passerelle",
            "Detener el puente");
        add("Salvar o script do XCSoar",
            "Save the XCSoar script",
            "XCSoar-Skript speichern",
            "Enregistrer le script XCSoar",
            "Guardar el script de XCSoar");
        add("Escolher a pasta do XCSoar (org.xcsoar.play)",
            "Choose the XCSoar folder (org.xcsoar.play)",
            "XCSoar-Ordner wählen (org.xcsoar.play)",
            "Choisir le dossier XCSoar (org.xcsoar.play)",
            "Elegir la carpeta de XCSoar (org.xcsoar.play)");
        add("Marcar a pista aqui",
            "Mark the airfield here",
            "Flugplatz hier markieren",
            "Marquer le terrain ici",
            "Marcar la pista aquí");
        add("Planeio sem polar: %s:1 (tocar para mudar)",
            "Glide without polar: %s:1 (tap to change)",
            "Gleiten ohne Polare: %s:1 (tippen zum Ändern)",
            "Finesse sans polaire : %s:1 (toucher pour changer)",
            "Planeo sin polar: %s:1 (tocar para cambiar)");
        add("Ponte desligada",
            "Bridge is off",
            "Brücke ist aus",
            "Passerelle arrêtée",
            "Puente apagado");
        add("XCSoar: nada recebido",
            "XCSoar: nothing received",
            "XCSoar: nichts empfangen",
            "XCSoar : rien reçu",
            "XCSoar: nada recibido");
        add("XCSoar: %s leituras, última há %s s",
            "XCSoar: %s readings, last %s s ago",
            "XCSoar: %s Messwerte, letzter vor %s s",
            "XCSoar : %s mesures, dernière il y a %s s",
            "XCSoar: %s lecturas, última hace %s s");
        add("Relógio: %s entregues, %s falhas, %s comandos",
            "Watch: %s delivered, %s failed, %s commands",
            "Uhr: %s gesendet, %s Fehler, %s Befehle",
            "Montre : %s envoyés, %s échecs, %s commandes",
            "Reloj: %s entregados, %s fallos, %s órdenes");
        add("Pasta errada",
            "Wrong folder",
            "Falscher Ordner",
            "Mauvais dossier",
            "Carpeta equivocada");
        add("Você escolheu \"%s\". Volte um nível e escolha \"org.xcsoar.play\", que contém tasks, planes e waypoints.",
            "You chose \"%s\". Go up one level and choose \"org.xcsoar.play\", which holds tasks, planes and waypoints.",
            "Sie haben \"%s\" gewählt. Gehen Sie eine Ebene höher und wählen Sie \"org.xcsoar.play\" mit tasks, planes und waypoints.",
            "Vous avez choisi « %s ». Remontez d'un niveau et choisissez « org.xcsoar.play », qui contient tasks, planes et waypoints.",
            "Eligió \"%s\". Suba un nivel y elija \"org.xcsoar.play\", que contiene tasks, planes y waypoints.");
        add("Pasta escolhida",
            "Folder chosen",
            "Ordner gewählt",
            "Dossier choisi",
            "Carpeta elegida");
        add("Script salvo",
            "Script saved",
            "Skript gespeichert",
            "Script enregistré",
            "Script guardado");
        add("Não foi possível salvar o script",
            "Could not save the script",
            "Skript konnte nicht gespeichert werden",
            "Impossible d'enregistrer le script",
            "No se pudo guardar el script");
        add("Prova: pasta do XCSoar não escolhida",
            "Task: XCSoar folder not chosen",
            "Aufgabe: XCSoar-Ordner nicht gewählt",
            "Épreuve : dossier XCSoar non choisi",
            "Prueba: carpeta de XCSoar no elegida");
        add("Prova: sem pontos no XCSoar",
            "Task: no points in XCSoar",
            "Aufgabe: keine Punkte in XCSoar",
            "Épreuve : aucun point dans XCSoar",
            "Prueba: sin puntos en XCSoar");
        add("Prova: %s pontos",
            "Task: %s points",
            "Aufgabe: %s Punkte",
            "Épreuve : %s points",
            "Prueba: %s puntos");
        add("Prova: tasks/Default.tsk não encontrada na pasta escolhida",
            "Task: tasks/Default.tsk not found in the chosen folder",
            "Aufgabe: tasks/Default.tsk im Ordner nicht gefunden",
            "Épreuve : tasks/Default.tsk introuvable dans le dossier",
            "Prueba: tasks/Default.tsk no está en la carpeta elegida");
        add("Pista: ainda não definida",
            "Airfield: not set yet",
            "Flugplatz: noch nicht festgelegt",
            "Terrain : pas encore défini",
            "Pista: aún sin definir");
        add("Pista: definida",
            "Airfield: set",
            "Flugplatz: festgelegt",
            "Terrain : défini",
            "Pista: definida");
        add("Na pasta: %s planador(es), %s aeródromo(s)",
            "In the folder: %s glider(s), %s airfield(s)",
            "Im Ordner: %s Flugzeug(e), %s Flugplätze",
            "Dans le dossier : %s planeur(s), %s terrain(s)",
            "En la carpeta: %s planeador(es), %s aeródromo(s)");
        add("Planador: %s",
            "Glider: %s",
            "Flugzeug: %s",
            "Planeur : %s",
            "Planeador: %s");
        add("nenhum com polar",
            "none with a polar",
            "keines mit Polare",
            "aucun avec polaire",
            "ninguno con polar");
        add("Destino: %s",
            "Target: %s",
            "Ziel: %s",
            "Destination : %s",
            "Destino: %s");
        add("Planadores do catálogo do XCSoar",
            "Gliders from XCSoar's catalogue",
            "Flugzeuge aus dem XCSoar-Katalog",
            "Planeurs du catalogue XCSoar",
            "Planeadores del catálogo de XCSoar");
        add("Sobre", "About", "Info", "À propos", "Acerca de");
        add("Projeto aberto e gratuito, sob a licença GPL-2.0 ou posterior. Aceitamos doações para mantê-lo e evoluí-lo.",
            "Open and free project, under the GPL-2.0 licence or later. Donations to maintain and improve it are welcome.",
            "Offenes, kostenloses Projekt unter GPL-2.0 oder neuer. Spenden für Pflege und Weiterentwicklung sind willkommen.",
            "Projet ouvert et gratuit, sous licence GPL-2.0 ou ultérieure. Les dons pour l'entretenir et le faire évoluer sont les bienvenus.",
            "Proyecto abierto y gratuito, bajo licencia GPL-2.0 o posterior. Aceptamos donativos para mantenerlo y mejorarlo.");
        add("Destino Casa: %s",
            "Home target: %s",
            "Ziel Heim: %s",
            "Retour vers : %s",
            "Destino Casa: %s");
        add("pista da decolagem",
            "take-off field",
            "Startplatz",
            "terrain de décollage",
            "pista de despegue");
        add("Ponte com o relógio",
            "Watch bridge",
            "Uhr-Brücke",
            "Passerelle montre",
            "Puente con el reloj");
        add("Ponte entre o XCSoar e o relógio ativa",
            "Bridge between XCSoar and the watch is on",
            "Brücke zwischen XCSoar und Uhr läuft",
            "Passerelle entre XCSoar et la montre active",
            "Puente entre XCSoar y el reloj activo");
        add("Porta %s ocupada",
            "Port %s is in use",
            "Port %s ist belegt",
            "Port %s occupé",
            "Puerto %s ocupado");
        add("Pista marcada aqui",
            "Airfield marked here",
            "Flugplatz hier markiert",
            "Terrain marqué ici",
            "Pista marcada aquí");
        add("Sem GPS do XCSoar",
            "No GPS from XCSoar",
            "Kein GPS von XCSoar",
            "Pas de GPS de XCSoar",
            "Sin GPS de XCSoar");
        add("Iniciando o Garmin Connect",
            "Starting Garmin Connect",
            "Garmin Connect wird gestartet",
            "Démarrage de Garmin Connect",
            "Iniciando Garmin Connect");
        add("Garmin Connect indisponível: %s",
            "Garmin Connect unavailable: %s",
            "Garmin Connect nicht verfügbar: %s",
            "Garmin Connect indisponible : %s",
            "Garmin Connect no disponible: %s");
        add("Nenhum relógio pareado no Garmin Connect",
            "No watch paired in Garmin Connect",
            "Keine Uhr in Garmin Connect gekoppelt",
            "Aucune montre associée dans Garmin Connect",
            "Ningún reloj vinculado en Garmin Connect");
        add("Relógio conectado, procurando o app",
            "Watch connected, looking for the app",
            "Uhr verbunden, App wird gesucht",
            "Montre connectée, recherche de l'appli",
            "Reloj conectado, buscando la app");
        add("Relógio não conectado",
            "Watch not connected",
            "Uhr nicht verbunden",
            "Montre non connectée",
            "Reloj no conectado");
        add("Falha no Garmin Connect: %s",
            "Garmin Connect failure: %s",
            "Fehler in Garmin Connect: %s",
            "Échec de Garmin Connect : %s",
            "Fallo de Garmin Connect: %s");
        add("Ligado a %s (app %s)",
            "Connected to %s (app %s)",
            "Verbunden mit %s (App %s)",
            "Connecté à %s (appli %s)",
            "Conectado a %s (app %s)");
        add("Sem retorno do relógio: %s",
            "No answer from the watch: %s",
            "Keine Antwort von der Uhr: %s",
            "Pas de retour de la montre : %s",
            "Sin respuesta del reloj: %s");
        add("Envio falhou: %s",
            "Sending failed: %s",
            "Senden fehlgeschlagen: %s",
            "Échec de l'envoi : %s",
            "Falló el envío: %s");
    }

    private L() { }

    private static void add(String pt, String... others) {
        TABLE.put(pt, others);
    }

    public static String t(String key, Object... parts) {
        return in(Locale.getDefault().getLanguage(), key, parts);
    }

    /** English for a language we do not have. */
    static String in(String language, String key, Object... parts) {
        String text = key;
        String[] row = TABLE.get(key);
        if (row != null && !"pt".equals(language)) {
            text = row[0];
            for (int i = 1; i < LANGUAGES.length; i++) {
                if (LANGUAGES[i].equals(language)) { text = row[i]; }
            }
        }
        return parts.length == 0 ? text : String.format(Locale.ROOT, text, parts);
    }
}

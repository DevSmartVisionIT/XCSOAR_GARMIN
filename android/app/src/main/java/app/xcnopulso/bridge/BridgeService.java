package app.xcnopulso.bridge;

import android.app.Notification;
import android.app.NotificationChannel;
import android.app.NotificationManager;
import android.app.Service;
import android.content.Intent;
import android.content.Context;
import android.content.SharedPreferences;
import android.database.Cursor;
import android.widget.Toast;
import android.net.Uri;
import android.provider.DocumentsContract;
import android.os.Handler;
import android.os.IBinder;
import android.os.Looper;
import android.os.PowerManager;
import android.os.SystemClock;
import java.io.ByteArrayOutputStream;
import java.io.InputStream;
import java.nio.charset.StandardCharsets;
import java.util.HashMap;
import java.util.ArrayList;
import java.util.Collections;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.UUID;

/** Keeps the bridge alive while XCSoar is in front or the screen is off. */
public class BridgeService extends Service {
    static final String TEST = "app.xcnopulso.bridge.TEST";
    static final String MARK_HOME = "app.xcnopulso.bridge.MARK_HOME";

    /** Read by the screen; null while the bridge is stopped. */
    static BridgeService running;

    private final Handler main = new Handler(Looper.getMainLooper());
    private Protocol protocol;
    private LocalServer server;
    private PowerManager.WakeLock awake;
    WatchLink watch;
    String error;
    int readings;
    long lastReadingAt;
    private int testSeconds;
    private Thread reader;
    String taskStatus = L.t("Prova: pasta do XCSoar não escolhida");

    private final Runnable look = new Runnable() {
        @Override public void run() {
            watch.findWatch();
            main.postDelayed(this, 5000);
        }
    };

    String homeStatus() {
        return protocol.home.field() == null ? L.t("Pista: ainda não definida") : L.t("Pista: definida");
    }

    void glideRatio(int ratio) {
        protocol.home.glideRatio = ratio;
    }

    private void keepHome() {
        double[] field = protocol.home.field();
        if (field == null) { return; }
        getSharedPreferences("bridge", MODE_PRIVATE).edit()
            .putString("field", field[0] + "," + field[1] + "," + field[2]).apply();
    }

    private String lastDefault;

    /** A task changed on the phone wins over the one picked on the watch. */
    private void followPhone() {
        String now = readFolder("tasks", ".tsk").get("Default.tsk");
        if (now == null) { return; }
        if (lastDefault != null && !lastDefault.equals(now)) { protocol.chooseTask(""); }
        lastDefault = now;
    }

    /** The saved tasks by name; Default.tsk is XCSoar's active one. */
    private void listTasks() {
        List<String> names = new ArrayList<>();
        for (String file : readFolder("tasks", ".tsk").keySet()) {
            String name = file.substring(0, file.length() - 4);
            if (!name.equalsIgnoreCase("Default")) { names.add(name); }
        }
        Collections.sort(names);
        protocol.tasks(names);
    }

    /** Every planes/*.xcp that has a polar, by file name. */
    private void readPlanes() {
        Map<String, Polar> found = new HashMap<>();
        for (Map.Entry<String, String> file : readFolder("planes", ".xcp").entrySet()) {
            Polar polar = Polar.parse(file.getValue());
            if (polar != null) { found.put(file.getKey().replaceFirst("(?i)\\.xcp$", ""), polar); }
        }
        Map<String, String> catalog = catalog(this);
        for (String name : getSharedPreferences("bridge", MODE_PRIVATE)
                .getStringSet("catalog", Collections.<String>emptySet())) {
            Polar polar = catalog.containsKey(name) ? Polar.parse(catalog.get(name)) : null;
            // A plane file of the pilot's own wins over the catalogue's.
            if (polar != null && !found.containsKey(name)) { found.put(name, polar); }
        }
        protocol.planes(found);
    }

    static Map<String, String> catalog(Context context) {
        try (InputStream in = context.getAssets().open("polars.tsv")) {
            ByteArrayOutputStream text = new ByteArrayOutputStream();
            byte[] buffer = new byte[4096];
            for (int n = in.read(buffer); n > 0; n = in.read(buffer)) { text.write(buffer, 0, n); }
            return Catalog.parse(new String(text.toByteArray(), StandardCharsets.UTF_8));
        } catch (Exception e) {
            return Collections.emptyMap();
        }
    }

    private void readFields() {
        Map<String, Fields.Field> found = Fields.empty();
        Map<String, Fields.Field> all = Fields.empty();
        for (String text : readFolder("waypoints", ".cup").values()) {
            Fields.read(text, found);
            Fields.read(text, all, false);
        }
        protocol.fields(found);
        protocol.waypoints(all);
    }

    /** File name to contents, for one kind of file in a folder of XCSoar's data. */
    private Map<String, String> readFolder(String name, String extension) {
        Map<String, String> files = new HashMap<>();
        String folder = getSharedPreferences("bridge", MODE_PRIVATE).getString("folder", null);
        if (folder == null) { return files; }
        try {
            Uri tree = Uri.parse(folder);
            Uri children = DocumentsContract.buildChildDocumentsUriUsingTree(tree,
                DocumentsContract.getTreeDocumentId(tree) + "/" + name);
            String[] columns = {DocumentsContract.Document.COLUMN_DOCUMENT_ID,
                DocumentsContract.Document.COLUMN_DISPLAY_NAME};
            try (Cursor cursor = getContentResolver().query(children, columns, null, null, null)) {
                while (cursor != null && cursor.moveToNext()) {
                    String file = cursor.getString(1);
                    if (!file.toLowerCase(Locale.ROOT).endsWith(extension)) { continue; }
                    files.put(file, readText(
                        DocumentsContract.buildDocumentUriUsingTree(tree, cursor.getString(0))));
                }
            }
        } catch (Exception e) {
            // No such folder: nothing to offer.
        }
        return files;
    }

    private String readText(Uri file) throws Exception {
        try (InputStream in = getContentResolver().openInputStream(file)) {
            ByteArrayOutputStream text = new ByteArrayOutputStream();
            byte[] buffer = new byte[4096];
            for (int n = in.read(buffer); n > 0 && text.size() < 2000000; n = in.read(buffer)) {
                text.write(buffer, 0, n);
            }
            return new String(text.toByteArray(), StandardCharsets.UTF_8);
        }
    }

    private void keepChoice() {
        getSharedPreferences("bridge", MODE_PRIVATE).edit()
            .putString("plane", protocol.chosenPlane())
            .putString("taskName", protocol.chosenTask())
            .putString("fieldName", protocol.chosenField()).apply();
    }

    String gliderStatus() {
        String glider = protocol.chosenPlane();
        String field = protocol.chosenField();
        return protocol.found()
            + (protocol.target().isEmpty() ? "" : "\n" + L.t("Destino: %s", protocol.target()))
            + "\n" + L.t("Planador: %s", glider.isEmpty() ? L.t("nenhum com polar") : glider)
            + "\n" + L.t("Destino Casa: %s", field.isEmpty() ? L.t("pista da decolagem") : field);
    }

    /** Reads tasks/Default.tsk off the main thread, every 10 s. */
    private void readTask() {
        String folder = getSharedPreferences("bridge", MODE_PRIVATE).getString("folder", null);
        if (folder == null) { return; }
        try {
            Uri tree = Uri.parse(folder);
            Uri file = DocumentsContract.buildDocumentUriUsingTree(tree,
                DocumentsContract.getTreeDocumentId(tree) + "/tasks/"
                    + (protocol.chosenTask().isEmpty() ? "Default" : protocol.chosenTask()) + ".tsk");
            try (InputStream in = getContentResolver().openInputStream(file)) {
                ByteArrayOutputStream text = new ByteArrayOutputStream();
                byte[] buffer = new byte[4096];
                for (int n = in.read(buffer); n > 0 && text.size() < 200000; n = in.read(buffer)) {
                    text.write(buffer, 0, n);
                }
                protocol.task(new String(text.toByteArray(), StandardCharsets.UTF_8));
            }
            int size = protocol.taskSize();
            taskStatus = size == 0 ? L.t("Prova: sem pontos no XCSoar") : L.t("Prova: %s pontos", size);
            if (!protocol.chosenTask().isEmpty()) { taskStatus += " (" + protocol.chosenTask() + ")"; }
        } catch (Exception e) {
            taskStatus = L.t("Prova: tasks/Default.tsk não encontrada na pasta escolhida");
        }
    }

    private final Runnable test = new Runnable() {
        @Override public void run() {
            if (testSeconds <= 0) { return; }
            testSeconds--;
            Map<String, String> sample = new HashMap<>();
            sample.put("alt", "1234");
            sample.put("gs", "25");
            sample.put("trk", "90");
            sample.put("vario", "1.5");
            sample.put("dist", "8400");
            sample.put("brg", "118");
            sample.put("arr", "320");
            watch.send(protocol.packet(sample, SystemClock.elapsedRealtime()));
            main.postDelayed(this, 1000);
        }
    };

    @Override
    public void onCreate() {
        super.onCreate();
        NotificationManager notifications = getSystemService(NotificationManager.class);
        notifications.createNotificationChannel(new NotificationChannel(
            "bridge", L.t("Ponte com o relógio"), NotificationManager.IMPORTANCE_LOW));
        startForeground(1, new Notification.Builder(this, "bridge")
            .setContentTitle("XC no pulso")
            .setContentText(L.t("Ponte entre o XCSoar e o relógio ativa"))
            .setSmallIcon(android.R.drawable.stat_notify_sync)
            .setOngoing(true)
            .build());
        awake = getSystemService(PowerManager.class)
            .newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "xcnopulso:bridge");
        awake.acquire(12 * 60 * 60 * 1000L);
        protocol = new Protocol(UUID.randomUUID().toString().substring(0, 8));
        SharedPreferences saved = getSharedPreferences("bridge", MODE_PRIVATE);
        protocol.home.glideRatio = saved.getInt("ld", 30);
        String[] field = saved.getString("field", "").split(",");
        if (field.length == 3) {
            protocol.home.field(Double.parseDouble(field[0]), Double.parseDouble(field[1]),
                Double.parseDouble(field[2]));
        }
        protocol.choose(saved.getString("plane", ""), saved.getString("fieldName", ""));
        protocol.chooseTask(saved.getString("taskName", ""));
        watch = new WatchLink(this, protocol);
        watch.start();
        try {
            server = new LocalServer(protocol, packet -> main.post(() -> {
                readings++;
                lastReadingAt = SystemClock.elapsedRealtime();
                testSeconds = 0;
                keepHome();
                watch.send(packet);
            }));
            server.start();
        } catch (Exception e) {
            error = L.t("Porta %s ocupada", LocalServer.PORT);
        }
        main.postDelayed(look, 5000);
        reader = new Thread(() -> {
            try {
                for (int turn = 0; ; turn++) {
                    listTasks();
                    followPhone();
                    readTask();
                    readPlanes();
                    if (turn % 30 == 0) { readFields(); }
                    keepChoice();
                    Thread.sleep(10000);
                }
            } catch (InterruptedException stop) { }
        });
        reader.start();
        running = this;
    }

    @Override
    public int onStartCommand(Intent intent, int flags, int startId) {
        if (intent != null && TEST.equals(intent.getAction())) {
            main.removeCallbacks(test);
            testSeconds = 30;
            main.post(test);
        }
        if (intent != null && MARK_HOME.equals(intent.getAction())) {
            boolean marked = protocol.markHome();
            if (marked) { keepHome(); }
            Toast.makeText(this, marked ? L.t("Pista marcada aqui") : L.t("Sem GPS do XCSoar"),
                Toast.LENGTH_LONG).show();
        }
        return START_STICKY;
    }

    @Override
    public void onDestroy() {
        running = null;
        main.removeCallbacksAndMessages(null);
        reader.interrupt();
        if (server != null) { server.close(); }
        watch.stop();
        if (awake.isHeld()) { awake.release(); }
        super.onDestroy();
    }

    @Override
    public IBinder onBind(Intent intent) {
        return null;
    }
}

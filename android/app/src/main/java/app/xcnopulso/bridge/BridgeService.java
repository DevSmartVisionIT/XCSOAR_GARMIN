package app.xcnopulso.bridge;

import android.app.Notification;
import android.app.NotificationChannel;
import android.app.NotificationManager;
import android.app.Service;
import android.content.Intent;
import android.content.SharedPreferences;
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
    String taskStatus = "Prova: pasta do XCSoar não escolhida";

    private final Runnable look = new Runnable() {
        @Override public void run() {
            watch.findWatch();
            main.postDelayed(this, 5000);
        }
    };

    String homeStatus() {
        return protocol.home.field() == null ? "Pista: ainda não definida" : "Pista: definida";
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

    /** Reads tasks/Default.tsk off the main thread, every 10 s. */
    private void readTask() {
        String folder = getSharedPreferences("bridge", MODE_PRIVATE).getString("folder", null);
        if (folder == null) { return; }
        try {
            Uri tree = Uri.parse(folder);
            Uri file = DocumentsContract.buildDocumentUriUsingTree(tree,
                DocumentsContract.getTreeDocumentId(tree) + "/tasks/Default.tsk");
            try (InputStream in = getContentResolver().openInputStream(file)) {
                ByteArrayOutputStream text = new ByteArrayOutputStream();
                byte[] buffer = new byte[4096];
                for (int n = in.read(buffer); n > 0 && text.size() < 200000; n = in.read(buffer)) {
                    text.write(buffer, 0, n);
                }
                protocol.task(new String(text.toByteArray(), StandardCharsets.UTF_8));
            }
            int size = protocol.taskSize();
            taskStatus = size == 0 ? "Prova: sem pontos no XCSoar" : "Prova: " + size + " pontos";
        } catch (Exception e) {
            taskStatus = "Prova: tasks/Default.tsk não encontrada na pasta escolhida";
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
            "bridge", "Ponte com o relógio", NotificationManager.IMPORTANCE_LOW));
        startForeground(1, new Notification.Builder(this, "bridge")
            .setContentTitle("XC no pulso")
            .setContentText("Ponte entre o XCSoar e o relógio ativa")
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
            error = "Porta " + LocalServer.PORT + " ocupada";
        }
        main.postDelayed(look, 5000);
        reader = new Thread(() -> {
            try {
                while (true) {
                    readTask();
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
            Toast.makeText(this, marked ? "Pista marcada aqui" : "Sem GPS do XCSoar",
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

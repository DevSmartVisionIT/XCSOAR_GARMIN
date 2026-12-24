package app.xcnopulso.bridge;

import android.content.Context;
import android.os.SystemClock;
import com.garmin.android.connectiq.ConnectIQ;
import com.garmin.android.connectiq.IQApp;
import com.garmin.android.connectiq.IQDevice;
import java.util.List;
import java.util.Map;

/** The Garmin Mobile SDK side. Everything here runs on the main thread. */
final class WatchLink {
    /** The identifiers the watch app has been published or sideloaded with. */
    private static final String[] APP_IDS = {
        "a18e282150f24979900ab38d6d02e92b",   // store beta build
        "b824fc56ff934cc4a9a7eba74bc8fdea",   // store listing
        "d7e8ce32a62c431fa5837c8151742ad1",   // project build, by cable
    };
    private static final long SEND_TIMEOUT_MS = 10000;

    private final Context context;
    private final Protocol protocol;
    private ConnectIQ connect;
    private IQDevice device;
    private IQApp app;
    private boolean ready;
    private long sendingSince;

    String status = L.t("Iniciando o Garmin Connect");
    int delivered;
    int failed;
    int commands;

    WatchLink(Context context, Protocol protocol) {
        this.context = context;
        this.protocol = protocol;
    }

    void start() {
        connect = ConnectIQ.getInstance(context, ConnectIQ.IQConnectType.WIRELESS);
        connect.initialize(context, false, new ConnectIQ.ConnectIQListener() {
            @Override public void onSdkReady() {
                ready = true;
                findWatch();
            }
            @Override public void onInitializeError(ConnectIQ.IQSdkErrorStatus error) {
                status = L.t("Garmin Connect indisponível: %s", error);
            }
            @Override public void onSdkShutDown() {
                ready = false;
            }
        });
    }

    /** Looks again while there is no watch with the app. */
    void findWatch() {
        if (!ready || app != null) { return; }
        try {
            List<IQDevice> known = connect.getKnownDevices();
            if (known == null || known.isEmpty()) {
                status = L.t("Nenhum relógio pareado no Garmin Connect");
                return;
            }
            for (IQDevice candidate : known) {
                if (connect.getDeviceStatus(candidate) != IQDevice.IQDeviceStatus.CONNECTED) { continue; }
                device = candidate;
                for (String id : APP_IDS) { askFor(id); }
                status = L.t("Relógio conectado, procurando o app");
                return;
            }
            status = L.t("Relógio não conectado");
        } catch (Exception e) {
            status = L.t("Falha no Garmin Connect: %s", e.getClass().getSimpleName());
        }
    }

    private void askFor(String id) throws Exception {
        connect.getApplicationInfo(id, device, new ConnectIQ.IQApplicationInfoListener() {
            @Override public void onApplicationInfoReceived(IQApp found) {
                if (app != null) { return; }
                app = new IQApp(id);
                status = L.t("Ligado a %s (app %s)", device.getFriendlyName(), id.substring(0, 4));
                listen();
            }
            @Override public void onApplicationNotInstalled(String applicationId) { }
        });
    }

    private void listen() {
        try {
            connect.registerForAppEvents(device, app, (from, sender, messages, result) -> {
                for (Object message : messages) {
                    if (protocol.watchMessage(message, SystemClock.elapsedRealtime())) { commands++; }
                }
            });
        } catch (Exception e) {
            status = L.t("Sem retorno do relógio: %s", e.getClass().getSimpleName());
        }
    }

    /** One packet at a time: a reading that arrives while busy is dropped, not queued. */
    void send(Map<String, Object> packet) {
        if (app == null) {
            findWatch();
            return;
        }
        long now = SystemClock.elapsedRealtime();
        if (sendingSince != 0 && now - sendingSince < SEND_TIMEOUT_MS) { return; }
        sendingSince = now;
        try {
            connect.sendMessage(device, app, packet, (to, target, result) -> {
                sendingSince = 0;
                if (result == ConnectIQ.IQMessageStatus.SUCCESS) { delivered++; }
                else { failed++; }
            });
        } catch (Exception e) {
            sendingSince = 0;
            app = null;
            status = L.t("Envio falhou: %s", e.getClass().getSimpleName());
        }
    }

    void stop() {
        try {
            if (ready) {
                connect.unregisterAllForEvents();
                connect.shutdown(context);
            }
        } catch (Exception ignored) { }
        ready = false;
        app = null;
    }
}

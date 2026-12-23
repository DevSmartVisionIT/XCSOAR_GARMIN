package app.xcnopulso.bridge;

import android.Manifest;
import android.app.Activity;
import android.content.Intent;
import android.content.pm.PackageManager;
import android.graphics.Color;
import android.net.Uri;
import android.os.Build;
import android.os.Bundle;
import android.os.Handler;
import android.os.Looper;
import android.os.SystemClock;
import android.widget.Button;
import android.widget.LinearLayout;
import android.widget.TextView;
import android.widget.Toast;
import java.io.InputStream;
import java.io.OutputStream;

public class MainActivity extends Activity {
    private static final int SAVE_SCRIPT = 1;
    private static final int PICK_FOLDER = 2;

    private final Handler main = new Handler(Looper.getMainLooper());
    private TextView status;

    private final Runnable refresh = new Runnable() {
        @Override public void run() {
            status.setText(describe());
            main.postDelayed(this, 1000);
        }
    };

    @Override
    protected void onCreate(Bundle state) {
        super.onCreate(state);
        LinearLayout column = new LinearLayout(this);
        column.setOrientation(LinearLayout.VERTICAL);
        column.setBackgroundColor(Color.BLACK);
        int pad = (int) (24 * getResources().getDisplayMetrics().density);
        column.setPadding(pad, pad * 2, pad, pad);
        status = new TextView(this);
        status.setTextColor(Color.WHITE);
        status.setTextSize(18);
        column.addView(status);
        button(column, "Ligar a ponte", () ->
            startForegroundService(new Intent(this, BridgeService.class)));
        button(column, "Testar no relógio (30 s)", () ->
            startForegroundService(new Intent(this, BridgeService.class).setAction(BridgeService.TEST)));
        button(column, "Desligar a ponte", () ->
            stopService(new Intent(this, BridgeService.class)));
        button(column, "Salvar o script do XCSoar", () ->
            startActivityForResult(new Intent(Intent.ACTION_CREATE_DOCUMENT)
                .addCategory(Intent.CATEGORY_OPENABLE)
                .setType("application/octet-stream")
                .putExtra(Intent.EXTRA_TITLE, "init.lua"), SAVE_SCRIPT));
        button(column, "Escolher a pasta do XCSoar (prova)", () ->
            startActivityForResult(new Intent(Intent.ACTION_OPEN_DOCUMENT_TREE), PICK_FOLDER));
        button(column, "Marcar a pista aqui", () ->
            startForegroundService(new Intent(this, BridgeService.class)
                .setAction(BridgeService.MARK_HOME)));
        Button ratio = new Button(this);
        ratio.setText(ratioText(glideRatio()));
        ratio.setOnClickListener(view -> {
            int next = glideRatio() >= 45 ? 20 : glideRatio() + 5;
            getSharedPreferences("bridge", MODE_PRIVATE).edit().putInt("ld", next).apply();
            if (BridgeService.running != null) { BridgeService.running.glideRatio(next); }
            ratio.setText(ratioText(next));
        });
        column.addView(ratio);
        setContentView(column);
        if (Build.VERSION.SDK_INT >= 33 && checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS)
                != PackageManager.PERMISSION_GRANTED) {
            requestPermissions(new String[] {Manifest.permission.POST_NOTIFICATIONS}, 0);
        }
    }

    private int glideRatio() {
        return getSharedPreferences("bridge", MODE_PRIVATE).getInt("ld", 30);
    }

    private static String ratioText(int ratio) {
        return "Planeio até a pista: " + ratio + ":1 (tocar para mudar)";
    }

    private void button(LinearLayout column, String text, Runnable action) {
        Button button = new Button(this);
        button.setText(text);
        button.setOnClickListener(view -> action.run());
        column.addView(button);
    }

    private String describe() {
        BridgeService bridge = BridgeService.running;
        if (bridge == null) { return "Ponte desligada\n"; }
        if (bridge.error != null) { return bridge.error + "\n"; }
        String xcsoar = bridge.readings == 0 ? "XCSoar: nada recebido"
            : "XCSoar: " + bridge.readings + " leituras, última há "
                + (SystemClock.elapsedRealtime() - bridge.lastReadingAt) / 1000 + " s";
        return bridge.watch.status + "\n" + xcsoar
            + "\n" + bridge.taskStatus + "\n" + bridge.homeStatus()
            + "\nRelógio: " + bridge.watch.delivered + " entregues, "
            + bridge.watch.failed + " falhas, " + bridge.watch.commands + " comandos\n";
    }

    @Override
    protected void onActivityResult(int request, int result, Intent data) {
        if (result != RESULT_OK || data == null) { return; }
        if (request == PICK_FOLDER) {
            getContentResolver().takePersistableUriPermission(data.getData(),
                Intent.FLAG_GRANT_READ_URI_PERMISSION);
            getSharedPreferences("bridge", MODE_PRIVATE).edit()
                .putString("folder", data.getData().toString()).apply();
            Toast.makeText(this, "Pasta escolhida", Toast.LENGTH_LONG).show();
            return;
        }
        Uri target = data.getData();
        try (InputStream in = getAssets().open("init.lua");
             OutputStream out = getContentResolver().openOutputStream(target, "wt")) {
            byte[] buffer = new byte[4096];
            for (int n = in.read(buffer); n > 0; n = in.read(buffer)) { out.write(buffer, 0, n); }
            Toast.makeText(this, "Script salvo", Toast.LENGTH_LONG).show();
        } catch (Exception e) {
            Toast.makeText(this, "Não foi possível salvar o script", Toast.LENGTH_LONG).show();
        }
    }

    @Override
    protected void onResume() {
        super.onResume();
        main.post(refresh);
    }

    @Override
    protected void onPause() {
        main.removeCallbacks(refresh);
        super.onPause();
    }
}

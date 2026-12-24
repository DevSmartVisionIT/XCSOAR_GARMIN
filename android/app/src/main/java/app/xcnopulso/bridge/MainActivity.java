package app.xcnopulso.bridge;

import android.Manifest;
import android.app.Activity;
import android.content.Intent;
import android.provider.DocumentsContract;
import android.app.AlertDialog;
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
import java.util.HashSet;
import java.util.Set;

public class MainActivity extends Activity {
    private static final int SAVE_SCRIPT = 1;
    private static final int PICK_FOLDER = 2;

    private final Handler main = new Handler(Looper.getMainLooper());
    private TextView status;

    private final Runnable refresh = new Runnable() {
        @Override public void run() {
            status.setText("XC no pulso  v" + version() + "\n" + describe());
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
        button(column, L.t("Ligar a ponte"), () ->
            startForegroundService(new Intent(this, BridgeService.class)));
        button(column, L.t("Testar no relógio (30 s)"), () ->
            startForegroundService(new Intent(this, BridgeService.class).setAction(BridgeService.TEST)));
        button(column, L.t("Desligar a ponte"), () ->
            stopService(new Intent(this, BridgeService.class)));
        button(column, L.t("Salvar o script do XCSoar"), () ->
            startActivityForResult(new Intent(Intent.ACTION_CREATE_DOCUMENT)
                .addCategory(Intent.CATEGORY_OPENABLE)
                .setType("application/octet-stream")
                .putExtra(Intent.EXTRA_TITLE, "init.lua"), SAVE_SCRIPT));
        button(column, L.t("Escolher a pasta do XCSoar (org.xcsoar.play)"), () ->
            startActivityForResult(new Intent(Intent.ACTION_OPEN_DOCUMENT_TREE)
                // Opens on XCSoar's folder, not on wherever the picker was last.
                .putExtra(DocumentsContract.EXTRA_INITIAL_URI, DocumentsContract.buildDocumentUri(
                    "com.android.externalstorage.documents",
                    "primary:Android/media/org.xcsoar.play")), PICK_FOLDER));
        button(column, L.t("Planadores do catálogo do XCSoar"), this::pickGliders);
        button(column, L.t("Marcar a pista aqui"), () ->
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
        button(column, L.t("Sobre") + " · v" + version(), this::about);
        setContentView(column);
        if (Build.VERSION.SDK_INT >= 33 && checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS)
                != PackageManager.PERMISSION_GRANTED) {
            requestPermissions(new String[] {Manifest.permission.POST_NOTIFICATIONS}, 0);
        }
    }

    /** The ticked gliders are offered on the watch, next to the plane files. */
    private void pickGliders() {
        String[] names = BridgeService.catalog(this).keySet().toArray(new String[0]);
        Set<String> kept = new HashSet<>(getSharedPreferences("bridge", MODE_PRIVATE)
            .getStringSet("catalog", new HashSet<String>()));
        boolean[] ticked = new boolean[names.length];
        for (int i = 0; i < names.length; i++) { ticked[i] = kept.contains(names[i]); }
        new AlertDialog.Builder(this)
            .setTitle(L.t("Planadores do catálogo do XCSoar"))
            .setMultiChoiceItems(names, ticked, (dialog, which, on) -> {
                if (on) { kept.add(names[which]); } else { kept.remove(names[which]); }
            })
            .setPositiveButton("OK", (dialog, which) -> getSharedPreferences("bridge", MODE_PRIVATE)
                .edit().putStringSet("catalog", kept).apply())
            .setNegativeButton(android.R.string.cancel, null)
            .show();
    }

    private String version() {
        try {
            return getPackageManager().getPackageInfo(getPackageName(), 0).versionName;
        } catch (PackageManager.NameNotFoundException e) {
            return "?";
        }
    }

    private void about() {
        new AlertDialog.Builder(this)
            .setTitle("XC no pulso  v" + version())
            .setMessage(L.t("Projeto aberto e gratuito, sob a licença GPL-2.0 ou posterior. Aceitamos doações para mantê-lo e evoluí-lo.")
                + "\n\nhttps://github.com/sponsors/DevSmartVisionIT")
            .setPositiveButton("OK", null)
            .setNeutralButton("GitHub Sponsors", (dialog, which) -> startActivity(new Intent(
                Intent.ACTION_VIEW, Uri.parse("https://github.com/sponsors/DevSmartVisionIT"))))
            .show();
    }

    private int glideRatio() {
        return getSharedPreferences("bridge", MODE_PRIVATE).getInt("ld", 30);
    }

    private static String ratioText(int ratio) {
        return L.t("Planeio sem polar: %s:1 (tocar para mudar)", ratio);
    }

    private void button(LinearLayout column, String text, Runnable action) {
        Button button = new Button(this);
        button.setText(text);
        button.setOnClickListener(view -> action.run());
        column.addView(button);
    }

    private String describe() {
        BridgeService bridge = BridgeService.running;
        if (bridge == null) { return L.t("Ponte desligada") + "\n"; }
        if (bridge.error != null) { return bridge.error + "\n"; }
        String xcsoar = bridge.readings == 0 ? L.t("XCSoar: nada recebido")
            : L.t("XCSoar: %s leituras, última há %s s", bridge.readings,
                (SystemClock.elapsedRealtime() - bridge.lastReadingAt) / 1000);
        return bridge.watch.status + "\n" + xcsoar
            + "\n" + bridge.taskStatus + "\n" + bridge.homeStatus() + "\n" + bridge.gliderStatus()
            + "\n" + L.t("Relógio: %s entregues, %s falhas, %s comandos", bridge.watch.delivered,
                bridge.watch.failed, bridge.watch.commands) + "\n";
    }

    @Override
    protected void onActivityResult(int request, int result, Intent data) {
        if (result != RESULT_OK || data == null) { return; }
        if (request == PICK_FOLDER) {
            String chosen = DocumentsContract.getTreeDocumentId(data.getData());
            if (chosen.matches("(?i).*/(tasks|planes|waypoints|lua|profiles)")) {
                new AlertDialog.Builder(this)
                    .setTitle(L.t("Pasta errada"))
                    .setMessage(L.t("Você escolheu \"%s\". Volte um nível e escolha \"org.xcsoar.play\", que contém tasks, planes e waypoints.",
                        chosen.substring(chosen.lastIndexOf('/') + 1)))
                    .setPositiveButton("OK", null).show();
                return;
            }
            getContentResolver().takePersistableUriPermission(data.getData(),
                Intent.FLAG_GRANT_READ_URI_PERMISSION);
            getSharedPreferences("bridge", MODE_PRIVATE).edit()
                .putString("folder", data.getData().toString()).apply();
            Toast.makeText(this, L.t("Pasta escolhida"), Toast.LENGTH_LONG).show();
            return;
        }
        Uri target = data.getData();
        try (InputStream in = getAssets().open("init.lua");
             OutputStream out = getContentResolver().openOutputStream(target, "wt")) {
            byte[] buffer = new byte[4096];
            for (int n = in.read(buffer); n > 0; n = in.read(buffer)) { out.write(buffer, 0, n); }
            Toast.makeText(this, L.t("Script salvo"), Toast.LENGTH_LONG).show();
        } catch (Exception e) {
            Toast.makeText(this, L.t("Não foi possível salvar o script"), Toast.LENGTH_LONG).show();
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

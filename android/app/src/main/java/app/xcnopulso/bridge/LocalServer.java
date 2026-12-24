package app.xcnopulso.bridge;

import android.os.SystemClock;
import java.io.BufferedReader;
import java.io.IOException;
import java.io.InputStreamReader;
import java.io.OutputStream;
import java.net.InetAddress;
import java.net.InetSocketAddress;
import java.net.ServerSocket;
import java.net.Socket;
import java.nio.charset.StandardCharsets;
import java.util.Map;

/**
 * Answers the XCSoar script on this phone only. XCSoar waits for the answer on
 * its screen thread, so nothing slow may happen before it is written.
 */
final class LocalServer extends Thread {
    static final int PORT = 4353;

    interface Readings {
        void onReading(Map<String, Object> packet);
    }

    private final Protocol protocol;
    private final Readings readings;
    private final ServerSocket socket;

    LocalServer(Protocol protocol, Readings readings) throws IOException {
        this.protocol = protocol;
        this.readings = readings;
        socket = new ServerSocket();
        socket.setReuseAddress(true);
        socket.bind(new InetSocketAddress(InetAddress.getByName("127.0.0.1"), PORT));
    }

    @Override
    public void run() {
        while (!socket.isClosed()) {
            try (Socket client = socket.accept()) {
                client.setSoTimeout(500);
                answer(client);
            } catch (IOException ignored) {
                // A dropped request: the script sends the next one in a second.
            }
        }
    }

    private void answer(Socket client) throws IOException {
        BufferedReader in = new BufferedReader(
            new InputStreamReader(client.getInputStream(), StandardCharsets.US_ASCII), 2048);
        Map<String, String> query = Protocol.parseRequest(in.readLine());
        String header;
        do { header = in.readLine(); } while (header != null && !header.isEmpty());
        long now = SystemClock.elapsedRealtime();
        String body = "";
        if (query != null) {
            protocol.executed(query.get("done"));
            body = protocol.takeCommand(now);
        }
        OutputStream out = client.getOutputStream();
        byte[] text = body.getBytes(StandardCharsets.UTF_8); // Task names may have accents.
        out.write(("HTTP/1.1 " + (query == null ? "404 Not Found" : "200 OK")
            + "\r\nContent-Type: text/plain\r\nContent-Length: " + text.length
            + "\r\nConnection: close\r\n\r\n").getBytes(StandardCharsets.US_ASCII));
        out.write(text);
        out.flush();
        if (query != null) { readings.onReading(protocol.packet(query, now)); }
    }

    void close() {
        try { socket.close(); } catch (IOException ignored) { }
    }
}

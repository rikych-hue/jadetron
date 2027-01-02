import java.io.*;
import java.nio.*;
import java.nio.file.*;
import java.util.*;

/** Reduce las mallas de Jadetron a un solo archivo ligero para el celular. Uso: java Convierte.java carpeta_godot salida.bin */
public class Convierte {
    static ByteBuffer lee(Path p) throws IOException { return ByteBuffer.wrap(Files.readAllBytes(p)).order(ByteOrder.LITTLE_ENDIAN); }
    static float[] fl(ByteBuffer b, int n) { float[] r = new float[n]; for (int i = 0; i < n; i++) r[i] = b.getFloat(); return r; }
    static byte n8(float v) { return (byte) Math.round(Math.max(-1, Math.min(1, v)) * 127); }

    static float[] tex;
    static float punto(int x, int y, int c) { x = Math.max(0, Math.min(511, x)); y = Math.max(0, Math.min(4607, y)); return tex[(y * 512 + x) * 3 + c]; }
    static float capa(float u, float v, int k, int c) {
        float x = u * 512 - 0.5f, y = (Math.max(0.001f, Math.min(0.999f, v)) + k) / 9f * 4608 - 0.5f;
        int i = (int) Math.floor(x), j = (int) Math.floor(y); float a = x - i, b = y - j;
        return (punto(i, j, c) * (1 - a) + punto(i + 1, j, c) * a) * (1 - b) + (punto(i, j + 1, c) * (1 - a) + punto(i + 1, j + 1, c) * a) * b;
    }

    public static void main(String[] a) throws Exception {
        Path g = Paths.get(a[0]);
        ByteBuffer f = lee(g.resolve("cabeza.bin")), fb = lee(g.resolve("boca.bin"));
        ByteBuffer t = lee(g.resolve("boca_pelo.bin")); tex = fl(t, 512 * 4608 * 3);
        int[] cuantos = {74460, 4464, 4608, 9840, 12600}; int[] pieza = {0, 5, -1, 3, 4};
        try (DataOutputStream o = new DataOutputStream(new BufferedOutputStream(Files.newOutputStream(Paths.get(a[1]))))) {
            o.writeInt(6);
            for (int m = 0; m < 5; m++) {
                int n = cuantos[m]; float[] v = fl(f, n * 3), de = fl(f, n * 3), no = fl(f, n * 3), uv = fl(f, n * 2);
                float[] bm = new float[n]; float[][] bd = new float[3][n * 4];
                if (pieza[m] == 0 || pieza[m] > 2 && pieza[m] < 5) { bm = fl(fb, n); for (int j = 0; j < 3; j++) bd[j] = fl(fb, n * 4); }
                if (pieza[m] < 0) continue;      // la cornea no se ve en lineas
                float[][] d = new float[n][21]; float max = 1e-6f;
                for (int k = 0; k < n; k++) {
                    for (int c = 0; c < 3; c++) {
                        if (pieza[m] == 0) { d[k][c] = de[k * 3 + c]; for (int j = 0; j < 3; j++) d[k][12 + j * 3 + c] = capa(uv[k * 2], uv[k * 2 + 1], 3 + j, c); }
                        for (int j = 0; j < 3; j++) d[k][3 + j * 3 + c] = bd[j][k * 4 + c];
                    }
                    for (float x : d[k]) max = Math.max(max, Math.abs(x));
                }
                Map<ByteBuffer, Integer> vistos = new HashMap<>(); ByteArrayOutputStream vs = new ByteArrayOutputStream(); int[] id = new int[n];
                for (int k = 0; k < n; k++) {
                    ByteBuffer b = ByteBuffer.allocate(72).order(ByteOrder.LITTLE_ENDIAN);
                    for (int c = 0; c < 3; c++) b.putFloat(v[k * 3 + c]);
                    for (int c = 0; c < 3; c++) b.put(n8(no[k * 3 + c])); b.put(n8(bm[k]));
                    for (int j = 0; j < 7; j++) { for (int c = 0; c < 3; c++) b.putShort((short) Math.round(d[k][j * 3 + c] / max * 32767)); b.putShort((short) 0); }
                    b.flip(); Integer i = vistos.get(b);
                    if (i == null) { i = vistos.size(); vistos.put(b, i); vs.write(b.array()); }
                    id[k] = i;
                }
                escribe(o, pieza[m], vistos.size(), 72, max, vs.toByteArray(), id);
            }
            String[] tela = {"camiseta.bin", "capa.bin"};
            for (int m = 0; m < 2; m++) {
                ByteBuffer b = lee(g.resolve(tela[m])); int nv = b.getInt(), ni = b.getInt();
                float[] v = fl(b, nv * 3), no = fl(b, nv * 3), uv = fl(b, nv * 2); int[] id = new int[ni]; for (int k = 0; k < ni; k++) id[k] = b.getInt();
                ByteBuffer s = ByteBuffer.allocate(nv * 24).order(ByteOrder.LITTLE_ENDIAN);
                for (int k = 0; k < nv; k++) {
                    for (int c = 0; c < 3; c++) s.putFloat(v[k * 3 + c]);
                    for (int c = 0; c < 3; c++) s.put(n8(no[k * 3 + c])); s.put((byte) 0);
                    s.putFloat(uv[k * 2]); s.putFloat(uv[k * 2 + 1]);
                }
                escribe(o, 1 + m, nv, 24, 1, s.array(), id);
            }
        }
        System.out.printf("total %.1f MB%n", Files.size(Paths.get(a[1])) / 1048576.0);
    }

    static void escribe(DataOutputStream o, int pieza, int nv, int paso, float esc, byte[] v, int[] id) throws IOException {
        o.writeInt(pieza); o.writeInt(nv); o.writeInt(paso); o.writeInt(id.length); o.writeFloat(esc); o.write(v);
        ByteBuffer b = ByteBuffer.allocate(id.length * 4).order(ByteOrder.LITTLE_ENDIAN); for (int i : id) b.putInt(i); o.write(b.array());
        System.out.println("pieza " + pieza + ": " + nv + " vertices, " + id.length / 3 + " triangulos");
    }
}

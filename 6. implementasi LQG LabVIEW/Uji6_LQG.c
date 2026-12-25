/**
 * @file    Uji6_LQG.c
 * @brief   Implementasi Formula Node LabVIEW - Skema LQG Posisi (Tanpa Integrator)
 *          untuk Motor DC Quanser QNET DCMCT (NI ELVIS II+, Dev2)
 *
 * Arsitektur:
 *   Kalman Filter diskret (Ts = 5 ms, current estimator) + LQR posisi orde-2.
 *   Model state-space (Tahap 3):
 *     A = [0 1; 0 -8.7021], B = [0; 286.2139]
 *     Ad = [1 0.004893; 0 0.957423], Bd = [0.003526; 1.400383]
 *   Gain LQR (Tahap 4, thetaMax = 0.5 rad, omegaMax = 100 rad/s, umax = 10 V):
 *     K = [20.0000  0.3578]
 *   Gain Kalman (Tahap 5, Qn = 0.0167 V^2):
 *     M = [0.660226  0.000161;
 *          71.472649 0.052755]
 *
 * Catatan kesesuaian dengan LabVIEW Formula Node:
 *   - Di LabVIEW, tipe bawaan adalah float64/int32, konstanta pi sudah tersedia,
 *     dan fungsi abs() menerima bilangan pecahan (di C standar dipakai fabs()).
 *   - File ini membungkus logika Formula Node persis aslinya ke dalam fungsi C
 *     yang lengkap dan bisa dikompilasi untuk keperluan dokumentasi/verifikasi.
 *
 * Peta Array State (shift register st[] -> stn[], panjang 9):
 *   st[0] : theta estimasi Kalman (rad)
 *   st[1] : omega estimasi Kalman (rad/s)
 *   st[2] : u_prev = tegangan efektif model sebelumnya (V, dikoreksi Coulomb)
 *   st[3] : theta encoder terakumulasi (rad, sudah dibagi kappa = 1.1277)
 *   st[4] : hitungan pulsa counter encoder iterasi sebelumnya (pulsa)
 *   st[5] : offset tegangan/kecepatan tacho saat diam (rad/s)
 *   st[6] : waktu awal eksekusi VI (s) dari High Resolution Relative Seconds
 *   st[7] : arah putar encoder terakhir (+1 atau -1)
 *   st[8] : flag pengaman (0 = normal, 1 = trip / Vm dikunci 0 V)
 *
 * Peta Array Log Output (row[], panjang 9, dipisah tab di file .txt):
 *   row[0] : t nyata sejak Run (s)
 *   row[1] : setpoint posisi r (rad)
 *   row[2] : tegangan perintah ke motor Vo = Vs (V)
 *   row[3] : arus motor i dari AI0 (A, tanda terbalik dari sensor)
 *   row[4] : kecepatan sudut tacho wt setelah dikurangi offset (rad/s)
 *   row[5] : posisi encoder terakumulasi th_enc (rad, sudah /kappa)
 *   row[6] : posisi estimasi Kalman theta_hat (rad)
 *   row[7] : kecepatan estimasi Kalman omega_hat (rad/s)
 *   row[8] : waktu nominal it * dt / 1000 (s)
 */

#include <math.h>
#include <stdint.h>
#include <stdio.h>

typedef double float64;
typedef int32_t int32;

#ifndef PI
#define PI 3.14159265358979323846
#endif

/* =========================================================================
 * Konstanta Model, Sensor, Estimator, dan Pengendali (Ts = 0.005 s)
 * ========================================================================= */
#define N_ENCODER       1440.0      /* Resolusi encoder jalur A (pulsa/putaran) */
#define KAPPA_SKALA     1.1277      /* Faktor koreksi skala encoder / integral tacho */
#define N_KALIB_OFFSET  200         /* Jumlah sampel awal untuk kalibrasi offset (200 * 5 ms = 1 s) */
#define DEADBAND_ARAH   1.0         /* Deadband penentuan arah dari tacho (rad/s) */

/* Matriks sistem diskret ZOH (Ts = 5 ms) */
#define AD_12           0.004893
#define AD_22           0.957423
#define BD_1            0.003526
#define BD_2            1.400383

/* Gain Kalman Filter tunak (bentuk current estimator) */
#define M_11            0.660226
#define M_12            0.000161
#define M_21            71.472649
#define M_22            0.052755

/* Gain LQR posisi (tanpa integrator) */
#define K_THETA         20.0
#define K_OMEGA         0.3578

/* Ambang gesekan Coulomb (untuk input efektif model estimator) */
#define V_COULOMB       0.473
#define W_COULOMB_MIN   5.0

/* Batas pengaman perangkat keras */
#define ERR_POS_MAX     6.3         /* ~1 putaran (rad) */
#define OMEGA_MAX       150.0       /* Kecepatan maksimum pengaman (rad/s) */

/**
 * @brief Menjalankan satu iterasi (1 sampel, Ts = 5 ms) kendali Uji6 LQG.
 *
 * @param it    Indeks iterasi loop LabVIEW (0, 1, 2, ...)
 * @param ts    Waktu nyata dari High Resolution Relative Seconds (s)
 * @param dt    Periode sampling nominal dari kontrol Front Panel (ms, default 5)
 * @param Vm    Setpoint posisi dari kontrol Front Panel (derajat)
 * @param v     Array pembacaan AI: v[0] = arus motor (A), v[1] = tegangan tacho (V)
 * @param th    Hitungan pulsa kumulatif counter encoder CTR0 (jalur A)
 * @param Kt    Konstanta kalibrasi tacho dari manual QNET (2987 RPM/V)
 * @param G     Gain amplifier QNET DCMCT (Ka = 2.3 V/V)
 * @param Vmax  Batas saturasi tegangan motor (10 V)
 * @param st    State dari iterasi sebelumnya (shift register kiri, panjang 9)
 * @param stn   State baru untuk iterasi berikutnya (shift register kanan, panjang 9)
 * @param row   Baris data log (panjang 9)
 * @param t     Output waktu nyata relatif sejak Run (s)
 * @param i     Output arus motor (A)
 * @param wt    Output kecepatan tacho terkoreksi offset (rad/s)
 * @param ao    Output tegangan menuju kanal DAQ AO0 (V, sebelum dikuatkan amplifier Ka)
 * @param Vo    Output tegangan perintah motor sesudah saturasi & pengaman (V)
 * @param pos   Output posisi encoder terakumulasi (rad)
 */
void uji6_lqg_step(
    int32 it, float64 ts, float64 dt, float64 Vm,
    const float64 v[2], float64 th, float64 Kt, float64 G, float64 Vmax,
    const float64 st[9],
    float64 stn[9], float64 row[9],
    float64 *t, float64 *i, float64 *wt,
    float64 *ao, float64 *Vo, float64 *pos)
{
    float64 Vs, r, wtr, dc, ar, thp, wp, e1, e2, ue;
    int32 k;

    /* ---------------------------------------------------------------------
     * 1. INISIALISASI DAN PEMUATAN STATE DARI SHIFT REGISTER
     *    Pada it == 0 seluruh state dimulai dari 0; pada iterasi berikutnya
     *    state disalin dari st[] (iterasi sebelumnya) ke stn[].
     * --------------------------------------------------------------------- */
    for (k = 0; k < 9; k++) stn[k] = 0.0;
    if (it > 0) {
        for (k = 0; k < 9; k++) stn[k] = st[k];
    }

    /* ---------------------------------------------------------------------
     * 2. PENCATATAN WAKTU NYATA & KONVERSI SETPOINT
     *    - stn[6] menyimpan timestamp awal (it == 0).
     *    - t = waktu relatif aktual (untuk cek jitter loop terhadap nominal).
     *    - r = setpoint posisi dari derajat ke radian.
     * --------------------------------------------------------------------- */
    if (it == 0) stn[6] = ts;
    *t = ts - stn[6];
    r = Vm * PI / 180.0;

    /* ---------------------------------------------------------------------
     * 3. PEMBACAAN ARUS & TACHO + KALIBRASI OFFSET DIAM (1 DETIK PERTAMA)
     *    - v[0]: arus sensor motor (AI0).
     *    - v[1]: tegangan tacho (AI4), dikonversi dari RPM/V ke rad/s.
     *    - Selama it < 200 (1 detik pertama), rata-rata offset tacho dihitung
     *      secara inkremental ke stn[5], lalu dikurangkan pada setiap iterasi.
     * --------------------------------------------------------------------- */
    *i = v[0];
    wtr = v[1] * Kt * 2.0 * PI / 60.0;
    if (it < N_KALIB_OFFSET) {
        stn[5] = stn[5] + wtr / N_KALIB_OFFSET;
    }
    *wt = wtr - stn[5];

    /* ---------------------------------------------------------------------
     * 4. REKONSTRUKSI POSISI ENCODER JALUR A (TANPA ARAH KUADRATUR)
     *    - dc: selisih pulsa counter sejak iterasi lalu.
     *    - Selama kalibrasi (it < 200), perubahan pulsa diabaikan.
     *    - Karena hanya jalur A yang terpasang, arah putar (ar) ditentukan
     *      dari tanda kecepatan tacho (*wt) dengan deadband +/- 1 rad/s agar
     *      arah tidak bolak-balik akibat noise saat motor diam.
     *    - Posisi diubah ke rad (2*pi / 1440) dan dibagi faktor skala kappa
     *      (1.1277) agar konsisten dengan integral kecepatan tacho.
     * --------------------------------------------------------------------- */
    dc = th - stn[4];
    stn[4] = th;
    if (it < N_KALIB_OFFSET) dc = 0.0;

    ar = stn[7];
    if (ar == 0.0) ar = 1.0;
    if (*wt > DEADBAND_ARAH)  ar = 1.0;
    if (*wt < -DEADBAND_ARAH) ar = -1.0;
    stn[7] = ar;

    stn[3] = stn[3] + ar * dc * 2.0 * PI / N_ENCODER / KAPPA_SKALA;

    /* ---------------------------------------------------------------------
     * 5. KALMAN FILTER DISKRET (BENTUK CURRENT ESTIMATOR)
     *    a) Tahap Prediksi (Time Update): x_hat^- = Ad * x_hat + Bd * u_prev
     *    b) Inovasi (Residu pengukuran):  e = y - C * x_hat^-  (C = I_2)
     *    c) Tahap Koreksi (Measurement Update): x_hat = x_hat^- + M * e
     * --------------------------------------------------------------------- */
    thp = stn[0] + AD_12 * stn[1] + BD_1 * stn[2];
    wp  =          AD_22 * stn[1] + BD_2 * stn[2];

    e1 = stn[3] - thp;
    e2 = (*wt)  - wp;

    stn[0] = thp + M_11 * e1 + M_12 * e2;
    stn[1] = wp  + M_21 * e1 + M_22 * e2;

    /* ---------------------------------------------------------------------
     * 6. HUKUM KENDALI LQR POSISI + SATURASI TEGANGAN
     *    Vs = -K * (x_hat - [r; 0]) = -(20.0*(theta_hat - r) + 0.3578*omega_hat)
     *    Nilai Vs kemudian dibatasi pada rentang [-Vmax, +Vmax] (+/-10 V).
     * --------------------------------------------------------------------- */
    Vs = -(K_THETA * (stn[0] - r) + K_OMEGA * stn[1]);
    if (Vs > Vmax)  Vs = Vmax;
    if (Vs < -Vmax) Vs = -Vmax;

    /* ---------------------------------------------------------------------
     * 7. PENGUNCIAN SAAT KALIBRASI AWAL (1 DETIK PERTAMA)
     *    Tegangan dipaksa 0 V serta state posisi dan kecepatan direset ke 0
     *    sebelum kendali mulai aktif pada it == 200.
     * --------------------------------------------------------------------- */
    if (it < N_KALIB_OFFSET) {
        Vs = 0.0;
        stn[0] = 0.0;
        stn[1] = 0.0;
        stn[3] = 0.0;
    }

    /* ---------------------------------------------------------------------
     * 8. PENGAMAN (SAFETY LATCH)
     *    Jika galat posisi encoder > 6.3 rad (~1 putaran) atau |wt| > 150 rad/s,
     *    flag pengaman stn[8] dikunci ke 1 sehingga Vs dipaksa 0 V sampai VI
     *    dihentikan dan dijalankan ulang.
     * --------------------------------------------------------------------- */
    if (fabs(stn[3] - r) > ERR_POS_MAX || fabs(*wt) > OMEGA_MAX) {
        stn[8] = 1.0;
    }
    if (stn[8] > 0.5) {
        Vs = 0.0;
    }

    /* ---------------------------------------------------------------------
     * 9. INPUT EFEKTIF MODEL ESTIMATOR (KOMPENSASI GESEKAN COULOMB)
     *    Gesekan Coulomb sebesar 0.473 V HANYA dikurangkan pada u_prev yang
     *    masuk ke model prediksi Kalman (bukan ditambahkan ke tegangan motor
     *    sebenarnya) saat |omega_hat| > 5 rad/s.
     * --------------------------------------------------------------------- */
    ue = Vs;
    if (stn[1] > W_COULOMB_MIN)  ue = Vs - V_COULOMB;
    if (stn[1] < -W_COULOMB_MIN) ue = Vs + V_COULOMB;
    stn[2] = ue;

    /* ---------------------------------------------------------------------
     * 10. KELUARAN KE AKTUATOR DAN DATA LOGGING
     *     - ao = Vs / G (dibagi gain amplifier QNET Ka = 2.3 untuk kanal AO0)
     *     - row[0..8] disimpan ke file teks oleh LabVIEW setelah STOP.
     * --------------------------------------------------------------------- */
    *ao  = Vs / G;
    *Vo  = Vs;
    *pos = stn[3];

    row[0] = *t;
    row[1] = r;
    row[2] = *Vo;
    row[3] = *i;
    row[4] = *wt;
    row[5] = stn[3];
    row[6] = stn[0];
    row[7] = stn[1];
    row[8] = it * dt / 1000.0;
}

/* Contoh pemanggilan uji sederhana (opsional untuk verifikasi kompilasi) */
int main(void)
{
    float64 st[9] = {0}, stn[9] = {0}, row[9] = {0};
    float64 v[2] = {0.0, 0.0};
    float64 t, i, wt, ao, Vo, pos;

    uji6_lqg_step(
        0, 0.0, 5.0, 30.0, v, 0.0, 2987.0, 2.3, 10.0,
        st, stn, row, &t, &i, &wt, &ao, &Vo, &pos
    );

    printf("Uji6_LQG iterasi 0 OK -> Vo = %.3f V, pos = %.4f rad, r = %.4f rad\n",
           Vo, pos, row[1]);
    return 0;
}

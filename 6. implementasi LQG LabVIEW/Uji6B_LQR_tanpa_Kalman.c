/**
 * @file    Uji6B_LQR_tanpa_Kalman.c
 * @brief   Implementasi Formula Node LabVIEW - Skema B: LQR Tanpa Kalman Filter
 *          (Tanpa Integrator) untuk Kendali Posisi Motor DC Quanser QNET DCMCT
 *
 * Arsitektur:
 *   Umpan balik state langsung dari sensor (encoder + tacho) ke gain LQR posisi.
 *   Gain LQR (Tahap 4, sama persis dengan Uji6_LQG):
 *     K = [20.0000  0.3578]
 *
 * Perbedaan utama dengan Uji6_LQG:
 *   1. Tidak ada tahap prediksi dan koreksi Kalman Filter.
 *   2. Tidak ada kompensasi gesekan Coulomb u_prev (stn[2] selalu diisi 0).
 *   3. Sinyal umpan balik langsung berasal dari sensor mentah:
 *        theta -> th_enc (encoder jalur A, arah dari tanda tacho)
 *        omega -> wt (tacho terkoreksi offset, membawa noise komutasi/sensor)
 *   4. stn[0] dan stn[1] tetap diisi th_enc dan wt agar format log 9 kolom sama
 *      persis dengan Uji6_LQG dan Uji6A_LQG_integrator untuk perbandingan.
 *
 * Catatan kesesuaian dengan LabVIEW Formula Node:
 *   - Di LabVIEW, tipe bawaan adalah float64/int32, konstanta pi sudah tersedia,
 *     dan fungsi abs() menerima bilangan pecahan (di C standar dipakai fabs()).
 *
 * Peta Array State (shift register st[] -> stn[], panjang 9):
 *   st[0] : diisi th_enc (tidak ada estimasi Kalman)
 *   st[1] : diisi wt tacho (tidak ada estimasi Kalman)
 *   st[2] : selalu 0 (tidak ada u_prev untuk model estimator)
 *   st[3] : theta encoder terakumulasi (rad, sudah dibagi kappa = 1.1277)
 *   st[4] : hitungan pulsa counter encoder iterasi sebelumnya (pulsa)
 *   st[5] : offset kecepatan tacho saat diam (rad/s)
 *   st[6] : waktu awal eksekusi VI (s) dari High Resolution Relative Seconds
 *   st[7] : arah putar encoder terakhir (+1 atau -1)
 *   st[8] : flag pengaman (0 = normal, 1 = trip / Vm dikunci 0 V)
 *
 * Peta Array Log Output (row[], panjang 9, format identik dengan Uji6_LQG):
 *   row[0..8] = [t_nyata, r, Vo, i, wt, th_enc, th_enc, wt, t_nominal]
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
 * Konstanta Sensor, Pengendali LQR, dan Pengaman
 * ========================================================================= */
#define N_ENCODER       1440.0      /* Resolusi encoder jalur A (pulsa/putaran) */
#define KAPPA_SKALA     1.1277      /* Faktor koreksi skala encoder / integral tacho */
#define N_KALIB_OFFSET  200         /* Jumlah sampel awal untuk kalibrasi offset (1 s) */
#define DEADBAND_ARAH   1.0         /* Deadband penentuan arah dari tacho (rad/s) */

/* Gain LQR posisi (sama dengan Uji6_LQG, tanpa integrator) */
#define K_THETA         20.0
#define K_OMEGA         0.3578

/* Batas pengaman perangkat keras */
#define ERR_POS_MAX     6.3         /* ~1 putaran (rad) */
#define OMEGA_MAX       150.0       /* Kecepatan maksimum pengaman (rad/s) */

/**
 * @brief Menjalankan satu iterasi (1 sampel, Ts = 5 ms) kendali Uji6B LQR tanpa Kalman.
 */
void uji6B_lqr_tanpa_kalman_step(
    int32 it, float64 ts, float64 dt, float64 Vm,
    const float64 v[2], float64 th, float64 Kt, float64 G, float64 Vmax,
    const float64 st[9],
    float64 stn[9], float64 row[9],
    float64 *t, float64 *i, float64 *wt,
    float64 *ao, float64 *Vo, float64 *pos)
{
    float64 Vs, r, wtr, dc, ar;
    int32 k;

    /* ---------------------------------------------------------------------
     * 1. INISIALISASI DAN PEMUATAN STATE DARI SHIFT REGISTER (9 ELEMEN)
     * --------------------------------------------------------------------- */
    for (k = 0; k < 9; k++) stn[k] = 0.0;
    if (it > 0) {
        for (k = 0; k < 9; k++) stn[k] = st[k];
    }

    /* ---------------------------------------------------------------------
     * 2. PENCATATAN WAKTU NYATA & KONVERSI SETPOINT
     * --------------------------------------------------------------------- */
    if (it == 0) stn[6] = ts;
    *t = ts - stn[6];
    r = Vm * PI / 180.0;

    /* ---------------------------------------------------------------------
     * 3. PEMBACAAN ARUS & TACHO + KALIBRASI OFFSET DIAM (1 DETIK PERTAMA)
     * --------------------------------------------------------------------- */
    *i = v[0];
    wtr = v[1] * Kt * 2.0 * PI / 60.0;
    if (it < N_KALIB_OFFSET) {
        stn[5] = stn[5] + wtr / N_KALIB_OFFSET;
    }
    *wt = wtr - stn[5];

    /* ---------------------------------------------------------------------
     * 4. REKONSTRUKSI POSISI ENCODER JALUR A (ARAH DARI TACHO)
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
     * 5. PEMETAAN LANGSUNG SENSOR (TANPA KALMAN FILTER)
     *    Nilai sensor mentah langsung disalin ke stn[0] dan stn[1] supaya
     *    struktur log tetap seragam dengan Uji6 dan Uji6A.
     *    stn[2] = 0 karena tidak ada prediksi model / input efektif u_prev.
     * --------------------------------------------------------------------- */
    stn[0] = stn[3];
    stn[1] = *wt;
    stn[2] = 0.0;

    /* ---------------------------------------------------------------------
     * 6. HUKUM KENDALI LQR LANGSUNG + SATURASI TEGANGAN
     *    Noise tacho (*wt) masuk langsung ke tegangan perintah Vs melalui
     *    perkalian dengan K_OMEGA = 0.3578.
     * --------------------------------------------------------------------- */
    Vs = -(K_THETA * (stn[3] - r) + K_OMEGA * (*wt));
    if (Vs > Vmax)  Vs = Vmax;
    if (Vs < -Vmax) Vs = -Vmax;

    /* ---------------------------------------------------------------------
     * 7. PENGUNCIAN & RESET STATE SAAT KALIBRASI AWAL (1 DETIK PERTAMA)
     * --------------------------------------------------------------------- */
    if (it < N_KALIB_OFFSET) {
        Vs = 0.0;
        stn[0] = 0.0;
        stn[1] = 0.0;
        stn[3] = 0.0;
    }

    /* ---------------------------------------------------------------------
     * 8. PENGAMAN (SAFETY LATCH)
     * --------------------------------------------------------------------- */
    if (fabs(stn[3] - r) > ERR_POS_MAX || fabs(*wt) > OMEGA_MAX) {
        stn[8] = 1.0;
    }
    if (stn[8] > 0.5) {
        Vs = 0.0;
    }

    /* ---------------------------------------------------------------------
     * 9. KELUARAN KE AKTUATOR DAN DATA LOGGING (9 KOLOM)
     *    (Tidak ada langkah perhitungan u_prev/kompensasi Coulomb.)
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

    uji6B_lqr_tanpa_kalman_step(
        0, 0.0, 5.0, 30.0, v, 0.0, 2987.0, 2.3, 10.0,
        st, stn, row, &t, &i, &wt, &ao, &Vo, &pos
    );

    printf("Uji6B_LQR_tanpa_Kalman iterasi 0 OK -> Vo = %.3f V, pos = %.4f rad\n",
           Vo, pos);
    return 0;
}

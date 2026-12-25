/**
 * @file    Uji6A_LQG_integrator.c
 * @brief   Implementasi Formula Node LabVIEW - Skema A: LQG + Integrator (LQI)
 *          untuk Kendali Posisi Motor DC Quanser QNET DCMCT (NI ELVIS II+, Dev2)
 *
 * Arsitektur:
 *   Kalman Filter diskret (Ts = 5 ms, current estimator) + LQI posisi
 *   (state teraugmentasi [theta; omega; z] dengan z' = theta_enc - r).
 *   Model state-space (Tahap 3):
 *     A = [0 1; 0 -8.7021], B = [0; 286.2139]
 *     Ad = [1 0.004893; 0 0.957423], Bd = [0.003526; 1.400383]
 *   Gain LQI (Tahap 4, thetaMax = 0.5 rad, omegaMax = 100 rad/s, zMax = 0.5 rad.s):
 *     K = [20.3879  0.3612],  Ki = 20.0
 *   Gain Kalman (Tahap 5, Qn = 0.0167 V^2):
 *     M = [0.660226  0.000161;
 *          71.472649 0.052755]
 *
 * Perbedaan utama dengan Uji6_LQG:
 *   1. Array state bertambah dari 9 menjadi 10 (stn[9] = state integrator z).
 *   2. Gain LQR berubah menjadi K = [20.3879  0.3612] + suku integral Ki = 20.0.
 *   3. Galat integrator memakai posisi ENCODER terukur (ez = th_enc - r), bukan
 *      theta estimasi, supaya bias estimasi saat diam tidak menipu integrator.
 *   4. Dilengkapi anti-windup (conditional integration + clamp |z| <= Vmax/20).
 *
 * Catatan kesesuaian dengan LabVIEW Formula Node:
 *   - Di LabVIEW, tipe bawaan adalah float64/int32, konstanta pi sudah tersedia,
 *     dan fungsi abs() menerima bilangan pecahan (di C standar dipakai fabs()).
 *
 * Peta Array State (shift register st[] -> stn[], panjang 10):
 *   st[0] : theta estimasi Kalman (rad)
 *   st[1] : omega estimasi Kalman (rad/s)
 *   st[2] : u_prev = tegangan efektif model sebelumnya (V, dikoreksi Coulomb)
 *   st[3] : theta encoder terakumulasi (rad, sudah dibagi kappa = 1.1277)
 *   st[4] : hitungan pulsa counter encoder iterasi sebelumnya (pulsa)
 *   st[5] : offset kecepatan tacho saat diam (rad/s)
 *   st[6] : waktu awal eksekusi VI (s) dari High Resolution Relative Seconds
 *   st[7] : arah putar encoder terakhir (+1 atau -1)
 *   st[8] : flag pengaman (0 = normal, 1 = trip / Vm dikunci 0 V)
 *   st[9] : state integrator z = integral (theta_enc - r) dt (rad.s)
 *
 * Peta Array Log Output (row[], panjang 9, format identik dengan Uji6_LQG):
 *   row[0..8] = [t_nyata, r, Vo, i, wt, th_enc, theta_hat, omega_hat, t_nominal]
 *   (State z tidak ikut dicatat di file log, tetapi dapat dihitung ulang dari
 *    kolom posisi encoder dan setpoint.)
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
#define TS_NOMINAL      0.005       /* Periode sampling nominal (s) */
#define N_ENCODER       1440.0      /* Resolusi encoder jalur A (pulsa/putaran) */
#define KAPPA_SKALA     1.1277      /* Faktor koreksi skala encoder / integral tacho */
#define N_KALIB_OFFSET  200         /* Jumlah sampel awal untuk kalibrasi offset (1 s) */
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

/* Gain LQI posisi (dengan integrator) */
#define K_THETA         20.3879
#define K_OMEGA         0.3612
#define K_INT           20.0

/* Ambang gesekan Coulomb (untuk input efektif model estimator) */
#define V_COULOMB       0.473
#define W_COULOMB_MIN   5.0

/* Batas pengaman perangkat keras */
#define ERR_POS_MAX     6.3         /* ~1 putaran (rad) */
#define OMEGA_MAX       150.0       /* Kecepatan maksimum pengaman (rad/s) */

/**
 * @brief Menjalankan satu iterasi (1 sampel, Ts = 5 ms) kendali Uji6A LQG + Integrator.
 */
void uji6A_lqg_integrator_step(
    int32 it, float64 ts, float64 dt, float64 Vm,
    const float64 v[2], float64 th, float64 Kt, float64 G, float64 Vmax,
    const float64 st[10],
    float64 stn[10], float64 row[9],
    float64 *t, float64 *i, float64 *wt,
    float64 *ao, float64 *Vo, float64 *pos)
{
    float64 Vs, r, wtr, dc, ar, thp, wp, e1, e2, ue, ez;
    int32 k;

    /* ---------------------------------------------------------------------
     * 1. INISIALISASI DAN PEMUATAN STATE DARI SHIFT REGISTER (10 ELEMEN)
     *    Sama seperti Uji6, namun dengan tambahan stn[9] untuk integrator z.
     * --------------------------------------------------------------------- */
    for (k = 0; k < 10; k++) stn[k] = 0.0;
    if (it > 0) {
        for (k = 0; k < 10; k++) stn[k] = st[k];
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
     * 5. KALMAN FILTER DISKRET (BENTUK CURRENT ESTIMATOR)
     *    Prediksi lalu koreksi menggunakan inovasi encoder dan tacho.
     * --------------------------------------------------------------------- */
    thp = stn[0] + AD_12 * stn[1] + BD_1 * stn[2];
    wp  =          AD_22 * stn[1] + BD_2 * stn[2];

    e1 = stn[3] - thp;
    e2 = (*wt)  - wp;

    stn[0] = thp + M_11 * e1 + M_12 * e2;
    stn[1] = wp  + M_21 * e1 + M_22 * e2;

    /* ---------------------------------------------------------------------
     * 6. HUKUM KENDALI LQI POSISI + UPDATE INTEGRATOR DENGAN ANTI-WINDUP
     *    - Galat integrator ez memakai posisi ENCODER terukur (stn[3] - r),
     *      bukan estimasi Kalman, agar integrator tetap mendorong motor sampai
     *      posisi fisik benar-benar mencapai setpoint.
     *    - Tegangan dihitung dengan gain LQI:
     *        Vs = -(20.3879*(theta_hat - r) + 0.3612*omega_hat + 20.0*z)
     *    - Conditional Integration (anti-windup):
     *        * Jika Vs belum saturasi (|Vs| <= Vmax): z selalu diintegrasikan.
     *        * Jika Vs > Vmax (positif) dan ez > 0: z tetap diintegrasikan
     *          karena tanda negatif di depan hukum kendali membuat Vs turun
     *          (keluar dari saturasi).
     *        * Jika Vs < -Vmax (negatif) dan ez < 0: z tetap diintegrasikan
     *          karena membuat Vs naik (keluar dari saturasi).
     *        * Jika integrasi justru memperdalam saturasi, z ditahan.
     *    - Selain itu, nilai |z| dibatasi maksimum Vmax / Ki = 0.5 rad.s.
     * --------------------------------------------------------------------- */
    ez = stn[3] - r;
    Vs = -(K_THETA * (stn[0] - r) + K_OMEGA * stn[1] + K_INT * stn[9]);

    if (Vs <= Vmax && Vs >= -Vmax) stn[9] = stn[9] + ez * TS_NOMINAL;
    if (Vs > Vmax && ez > 0.0)     stn[9] = stn[9] + ez * TS_NOMINAL;
    if (Vs < -Vmax && ez < 0.0)    stn[9] = stn[9] + ez * TS_NOMINAL;

    if (stn[9] >  Vmax / K_INT) stn[9] =  Vmax / K_INT;
    if (stn[9] < -Vmax / K_INT) stn[9] = -Vmax / K_INT;

    /* Saturasi tegangan output motor (+/-10 V) */
    if (Vs > Vmax)  Vs = Vmax;
    if (Vs < -Vmax) Vs = -Vmax;

    /* ---------------------------------------------------------------------
     * 7. PENGUNCIAN & RESET STATE SAAT KALIBRASI AWAL (1 DETIK PERTAMA)
     *    Termasuk mereset integrator stn[9] = 0.
     * --------------------------------------------------------------------- */
    if (it < N_KALIB_OFFSET) {
        Vs = 0.0;
        stn[0] = 0.0;
        stn[1] = 0.0;
        stn[3] = 0.0;
        stn[9] = 0.0;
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
     * 9. INPUT EFEKTIF MODEL ESTIMATOR (KOMPENSASI GESEKAN COULOMB)
     *    Hanya digunakan untuk langkah prediksi Kalman berikutnya.
     * --------------------------------------------------------------------- */
    ue = Vs;
    if (stn[1] > W_COULOMB_MIN)  ue = Vs - V_COULOMB;
    if (stn[1] < -W_COULOMB_MIN) ue = Vs + V_COULOMB;
    stn[2] = ue;

    /* ---------------------------------------------------------------------
     * 10. KELUARAN KE AKTUATOR DAN DATA LOGGING (9 KOLOM)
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
    float64 st[10] = {0}, stn[10] = {0}, row[9] = {0};
    float64 v[2] = {0.0, 0.0};
    float64 t, i, wt, ao, Vo, pos;

    uji6A_lqg_integrator_step(
        0, 0.0, 5.0, 30.0, v, 0.0, 2987.0, 2.3, 10.0,
        st, stn, row, &t, &i, &wt, &ao, &Vo, &pos
    );

    printf("Uji6A_LQG_integrator iterasi 0 OK -> Vo = %.3f V, z = %.4f rad.s\n",
           Vo, stn[9]);
    return 0;
}

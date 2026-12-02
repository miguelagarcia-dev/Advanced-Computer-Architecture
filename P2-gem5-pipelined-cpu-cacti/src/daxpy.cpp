// DAXPY: Y = a*X + Y  (double arrays)
#include <cstdio>
#include <cstdlib>
#include <gem5/m5ops.h>

#define N 100000

static double X[N], Y[N];

int main() {
    srand(42);
    double a = 2.5;

    // ---- Block A: initialization (RNG, array fill) ----
    for (int i = 0; i < N; ++i) {
        X[i] = (double)rand() / RAND_MAX;
        Y[i] = (double)rand() / RAND_MAX;
    }

    m5_dump_reset_stats(0, 0);
    // ---- Block B: DAXPY loop ----
    for (int i = 0; i < N; ++i)
        Y[i] = a * X[i] + Y[i];
    m5_dump_reset_stats(0, 0);

    // ---- Block C: post-processing (sum, printf) ----
    double sum = 0.0;
    for (int i = 0; i < N; ++i) sum += Y[i];
    printf("sum = %f\n", sum);
    return 0;
}

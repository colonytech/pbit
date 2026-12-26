#include <stdio.h>
#include "../src/pbit_alpha_omega_waves.h"

int main(void) {
    int rc = pbit_alpha_omega_waves_selfcheck();
    if (rc != 0) { fprintf(stderr, "pbit_alpha_omega_waves FAILED rc=%d\n", rc); return rc; }
    printf("PBIT_ALPHA_OMEGA_WAVES_1_TO_7_PASS\n");
    return 0;
}
